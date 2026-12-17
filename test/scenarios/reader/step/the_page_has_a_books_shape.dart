import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';

/// Usage: And the page has a book's shape
///
/// An EPUB's sheet, taller than wide as a book's (0.55 to 0.72), on the
/// desk: not a sheet as wide as the screen.
Future<void> thePageHasABooksShape(WidgetTester tester) async {
  final sheet = tester.getSize(find.byKey(ReaderScreen.pages));
  expect(sheet.width / sheet.height, inInclusiveRange(0.55, 0.72));
  expect(
    sheet.width,
    lessThan(tester.getSize(find.byType(ReaderScreen)).width),
  );
}
