import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';

/// Usage: When I swipe two fingers {'down'} on the touchpad with Ctrl
///
/// Over the page, 200 px the way said in small moves, as a touchpad sends
/// them (on Linux, macOS and Windows a pan, not the wheel's events), Ctrl
/// held down all along.
Future<void> iSwipeTwoFingersOnTheTouchpadWithCtrl(
  WidgetTester tester,
  String way,
) async {
  final direction = way == 'up' ? const Offset(0, -1) : const Offset(0, 1);
  final at = tester.getCenter(find.byKey(ReaderScreen.pages));
  final pointer = TestPointer(1, PointerDeviceKind.trackpad);
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendEventToBinding(pointer.panZoomStart(at));
  for (var i = 1; i <= 10; i++) {
    await tester.sendEventToBinding(
      pointer.panZoomUpdate(at, pan: direction * (20.0 * i)),
    );
    await tester.pump(const Duration(milliseconds: 16));
  }
  await tester.sendEventToBinding(pointer.panZoomEnd());
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pumpAndSettle();
}
