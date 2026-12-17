import 'package:flutter_test/flutter_test.dart';

/// Usage: Then I do not see a button {'Search in the book'}
///
/// By what it says under the mouse.
Future<void> iDoNotSeeAButton(WidgetTester tester, String tooltip) async {
  expect(find.byTooltip(tooltip), findsNothing);
}
