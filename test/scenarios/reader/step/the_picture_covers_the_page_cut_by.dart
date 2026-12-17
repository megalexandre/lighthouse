import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';

/// Usage: Then the picture covers the page, cut {190} by {300}
///
/// The scan shown, in its own shape ([width] × [height]), fills the sheet
/// edge to edge, a hair of its margin trimmed: whatever its cut, it sits
/// where every page of the book does.
Future<void> thePictureCoversThePageCutBy(
  WidgetTester tester,
  int width,
  int height,
) async {
  final sheet = tester.getRect(find.byKey(ReaderScreen.pages));
  final picture = tester.getRect(
    find.descendant(
      of: find.byKey(ReaderScreen.pages),
      matching: find.byKey(ReaderScreen.picture),
    ),
  );
  expect(picture.width / picture.height, closeTo(width / height, 0.005));
  expect(picture.left, lessThanOrEqualTo(sheet.left + 0.5));
  expect(picture.top, lessThanOrEqualTo(sheet.top + 0.5));
  expect(picture.right, greaterThanOrEqualTo(sheet.right - 0.5));
  expect(picture.bottom, greaterThanOrEqualTo(sheet.bottom - 0.5));
}
