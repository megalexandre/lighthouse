import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';

/// Usage: When I scroll the mouse wheel {'up'} with Ctrl
///
/// One notch over the page, Ctrl held down.
Future<void> iScrollTheMouseWheelWithCtrl(
  WidgetTester tester,
  String way,
) async {
  final pointer = TestPointer(1, PointerDeviceKind.mouse);
  final at = tester.getCenter(find.byKey(ReaderScreen.pages));
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendEventToBinding(pointer.hover(at));
  await tester.sendEventToBinding(
    pointer.scroll(Offset(0, way == 'down' ? 53 : -53)),
  );
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pumpAndSettle();
}
