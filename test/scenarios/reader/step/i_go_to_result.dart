import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';

/// Usage: When I go to result {3}
///
/// A tap on the search's result (counted from 1).
Future<void> iGoToResult(WidgetTester tester, int number) async {
  await tester.tap(find.byKey(ReaderScreen.searchResult(number - 1)));
  await tester.pumpAndSettle();
}
