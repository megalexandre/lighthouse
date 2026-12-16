import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/item/presentation/item_screen.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';

/// Usage: Then I am back on the page of {'series-vol-1'}
///
/// That book's page, the reader closed.
Future<void> iAmBackOnThePageOf(WidgetTester tester, String itemId) async {
  expect(find.byType(ReaderScreen), findsNothing);
  expect(tester.widget<ItemScreen>(find.byType(ItemScreen)).itemId, itemId);
}
