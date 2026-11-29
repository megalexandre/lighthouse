import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Usage: When I turn two pages in a row with the right arrow key
///
/// The second as soon as the first has turned (420 ms), not after the
/// screen settles: well within the reader's save delay.
Future<void> iTurnTwoPagesInARowWithTheRightArrowKey(
  WidgetTester tester,
) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 450));
  await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
  await tester.pumpAndSettle();
}
