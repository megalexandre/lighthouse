import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/item/presentation/item_screen.dart';

/// Usage: And I mark it watched
Future<void> iMarkItWatched(WidgetTester tester) async {
  await tester.tap(find.byKey(ItemScreen.watchedButton));
  await tester.pumpAndSettle();
}
