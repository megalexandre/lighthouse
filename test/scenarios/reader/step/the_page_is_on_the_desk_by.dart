import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';

/// Usage: Then the page is on the desk, {200} by {300}
///
/// The sheet that turns has the page's own shape, narrower than the screen:
/// the desk shows beside it.
Future<void> thePageIsOnTheDeskBy(
  WidgetTester tester,
  int width,
  int height,
) async {
  final sheet = tester.getSize(find.byKey(ReaderScreen.pages));
  expect(sheet.width / sheet.height, closeTo(width / height, 0.01));
  expect(
    sheet.width,
    lessThan(tester.getSize(find.byType(ReaderScreen)).width),
  );
}
