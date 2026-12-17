import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';

import 'world.dart';

/// Usage: When I start dragging the page with the mouse
///
/// The button goes down where the mouse is and it moves 40 px to the left,
/// the button still down (far enough to be no click).
Future<void> iStartDraggingThePageWithTheMouse(WidgetTester tester) async {
  final gesture = mouse!;
  await gesture.down(tester.getCenter(find.byKey(ReaderScreen.pages)));
  for (var i = 0; i < 4; i++) {
    await gesture.moveBy(const Offset(-10, 0));
    await tester.pump(const Duration(milliseconds: 16));
  }
  await tester.pumpAndSettle();
}
