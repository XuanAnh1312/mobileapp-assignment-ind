import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recipe_streams_mobile/main.dart';

void main() {
  testWidgets('Recipe Finder opens with recipes and Bookmarks navigation', (
    tester,
  ) async {
    await tester.pumpWidget(const RecipeApp());
    expect(find.text('Phở gà'), findsOneWidget);
    await tester.tap(find.text('Bookmarks'));
    await tester.pump();
    expect(find.text('Công thức đã lưu'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 8));
  });
}
