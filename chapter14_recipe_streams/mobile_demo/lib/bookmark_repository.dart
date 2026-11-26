import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

typedef Json = Map<String, dynamic>;

class BookmarkSnapshot {
  const BookmarkSnapshot({
    this.ids = const [],
    this.revision = 0,
    this.generation = '',
    this.traceId,
  });

  factory BookmarkSnapshot.fromJson(Json data) => BookmarkSnapshot(
    ids: List.unmodifiable((data['bookmarks'] as List).cast<String>()),
    revision: data['revision'] as int,
    generation: data['generation'] as String,
    traceId: data['traceId'] as String?,
  );

  final List<String> ids;
  final int revision;
  final String generation;
  final String? traceId;
}

class BookmarkRepository extends ChangeNotifier {
  BookmarkRepository(this.origin)
    : clientId = 'android-${DateTime.now().microsecondsSinceEpoch}';

  final Uri origin;
  final String clientId;
  final _http = http.Client();
  final _updates = StreamController<BookmarkSnapshot>.broadcast();
  final _reports = <String, Future<void>>{};
  http.Client? _listener;
  Timer? _retry;
  Timer? _pendingTimeout;
  bool _disposed = false;
  String? _pending;
  int _sequence = 0;
  String? _renderedTrace;

  bool connected = false;
  String? error;
  BookmarkSnapshot current = const BookmarkSnapshot();
  bool get saving => _pending != null;

  Stream<BookmarkSnapshot> watchBookmarks() => _updates.stream;

  Future<void> connect() async {
    if (_disposed || _listener != null) return;
    final listener = http.Client();
    _listener = listener;
    try {
      final request = http.Request('GET', origin.resolve('/api/events'));
      final response = await listener
          .send(request)
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) {
        throw StateError('HTTP ${response.statusCode}');
      }
      final lines = response.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .timeout(const Duration(seconds: 25));
      await for (final line in lines) {
        if (_disposed) return;
        if (line.startsWith('data: ')) {
          _receive(
            BookmarkSnapshot.fromJson(jsonDecode(line.substring(6)) as Json),
          );
        }
      }
    } catch (_) {
      if (!_disposed) error = 'Mất kết nối. Đang thử lại…';
    } finally {
      listener.close();
      _listener = null;
      if (!_disposed) {
        connected = false;
        notifyListeners();
        _retry = Timer(const Duration(seconds: 2), connect);
      }
    }
  }

  void _receive(BookmarkSnapshot next) {
    if (!connected) error = null;
    connected = true;
    final newGeneration = next.generation != current.generation;
    if (newGeneration || next.revision > current.revision) {
      if (newGeneration) _renderedTrace = null;
      current = next;
      _updates.sink.add(next);

      final id = next.traceId;
      if (id != null) {
        final report = _report(next, 'stream');
        _reports[id] = report;
        unawaited(
          report.whenComplete(() {
            if (_reports[id] == report) _reports.remove(id);
          }),
        );
      }
    }
    if (_pending == next.traceId) {
      _pending = null;
      _pendingTimeout?.cancel();
    }
    notifyListeners();
  }

  Future<void> setBookmark(String recipeId, bool saved) async {
    if (!connected || saving) return;
    final traceId = '$clientId-${++_sequence}';
    _pending = traceId;
    error = null;
    _pendingTimeout = Timer(const Duration(seconds: 10), () {
      if (_pending != traceId) return;
      _pending = null;
      error = 'Chưa nhận được snapshot mới. Hãy thử lại.';
      notifyListeners();
    });
    notifyListeners();
    try {
      final response = await _http
          .put(
            origin.resolve('/api/bookmarks/$recipeId'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'saved': saved,
              'traceId': traceId,
              'clientId': clientId,
            }),
          )
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) {
        throw StateError('HTTP ${response.statusCode}');
      }
    } catch (_) {
      if (_disposed || _pending != traceId) return;
      _pendingTimeout?.cancel();
      _pending = null;
      error = 'Yêu cầu lưu chưa thành công. Hãy thử lại.';
      notifyListeners();
    }
  }

  void markRendered(BookmarkSnapshot snapshot) {
    final id = snapshot.traceId;
    if (_disposed ||
        id == null ||
        id == _renderedTrace ||
        !identical(snapshot, current)) {
      return;
    }
    _renderedTrace = id;
    unawaited(_confirmRender(snapshot, _reports[id]));
  }

  Future<void> _confirmRender(
    BookmarkSnapshot snapshot,
    Future<void>? pendingStream,
  ) async {
    await pendingStream;
    await _report(snapshot, 'render');
  }

  Future<void> _report(BookmarkSnapshot snapshot, String stage) async {
    for (var attempt = 0; attempt < 2 && !_disposed; attempt++) {
      try {
        final response = await _http
            .post(
              origin.resolve('/api/traces/${snapshot.traceId}'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'stage': stage,
                'clientId': clientId,
                'generation': snapshot.generation,
                'revision': snapshot.revision,
                'bookmarks': snapshot.ids,
              }),
            )
            .timeout(const Duration(seconds: 3));
        if (response.statusCode < 500) return;
      } catch (_) {
        // The bookmark stays usable while the trace report is retried.
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _retry?.cancel();
    _pendingTimeout?.cancel();
    _listener?.close();
    _http.close();
    unawaited(_updates.close());
    super.dispose();
  }
}
