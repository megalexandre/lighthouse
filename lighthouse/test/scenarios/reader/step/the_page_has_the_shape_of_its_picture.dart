import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';

/// Usage: And the page has the shape of its picture
///
/// The sheet that turns is the comic's page (300 × 450), on the desk: not
/// a sheet as wide as the screen with the picture in its middle.
Future<void> thePageHasTheShapeOfItsPicture(WidgetTester tester) async {
  final sheet = tester.getSize(find.byKey(ReaderScreen.pages));
  expect(sheet.width / sheet.height, closeTo(300 / 450, 0.01));
  expect(
    sheet.width,
    lessThan(tester.getSize(find.byType(ReaderScreen)).width),
  );
}
