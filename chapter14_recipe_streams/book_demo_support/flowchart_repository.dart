import 'dart:async';

import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/widgets.dart';

import 'bookmark_repository.dart';
import 'package:recipes/data/models/current_recipe_data.dart';
import 'package:recipes/data/models/recipe.dart';
import 'package:recipes/data/repositories/memory_repository.dart';

class FlowchartRepository extends MemoryRepository {
  FlowchartRepository(Uri origin, this._catalog)
      : _remote = BookmarkRepository(origin);

  final Map<String, Recipe> _catalog;
  final BookmarkRepository _remote;
  StreamSubscription<BookmarkSnapshot>? _updates;
  BookmarkSnapshot? _appliedSnapshot;
  bool _closed = false;

  @override
  CurrentRecipeData build() {
    ref.onDispose(close);
    _updates = _remote.watchBookmarks().listen(_applySnapshot);
    unawaited(_remote.connect());
    return super.build();
  }

  @override
  Future<int> insertRecipe(Recipe recipe) async {
    await _setBookmark(recipe, true);
    return 0;
  }

  @override
  Future<void> deleteRecipe(Recipe recipe) => _setBookmark(recipe, false);

  Future<void> _setBookmark(Recipe recipe, bool saved) async {
    final id = recipe.id;
    if (id == null || !_catalog.containsKey(id.toString())) return;
    final currentlySaved = state.currentRecipes.any((item) => item.id == id);
    if (currentlySaved != saved) {
      await _remote.setBookmark(id.toString(), saved);
    }
  }

  void _applySnapshot(BookmarkSnapshot snapshot) {
    _appliedSnapshot = snapshot;
    final savedIds = snapshot.ids.toSet();
    final current = state.currentRecipes;
    final currentIds = current.map((recipe) => recipe.id.toString()).toSet();
    // The book repository publishes the updated recipes and groceries.
    for (final recipe in current) {
      if (!savedIds.contains(recipe.id.toString())) {
        unawaited(super.deleteRecipe(recipe));
      }
    }
    for (final id in snapshot.ids) {
      final recipe = _catalog[id];
      if (recipe != null && !currentIds.contains(id)) {
        unawaited(super.insertRecipe(recipe));
      }
    }
  }

  @override
  Stream<List<Recipe>> watchAllRecipes() {
    return super.watchAllRecipes().map((recipes) {
      final snapshot = _appliedSnapshot;
      // This stream is consumed by the book's Bookmarks StreamBuilder.
      final visibleIds = recipes.map((recipe) => recipe.id.toString()).toSet();
      if (snapshot != null && setEquals(snapshot.ids.toSet(), visibleIds)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!_closed) _remote.markRendered(snapshot);
        });
      }
      return recipes;
    });
  }

  @override
  void close() {
    if (_closed) return;
    _closed = true;
    unawaited(_updates?.cancel());
    _remote.dispose();
    super.close();
  }
}
