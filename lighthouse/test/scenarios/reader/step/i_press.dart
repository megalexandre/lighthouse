import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _keys = {
  'Left': LogicalKeyboardKey.arrowLeft,
  'Right': LogicalKeyboardKey.arrowRight,
  'Home': LogicalKeyboardKey.home,
  'End': LogicalKeyboardKey.end,
  'Esc': LogicalKeyboardKey.escape,
  'Backspace': LogicalKeyboardKey.backspace,
  'F11': LogicalKeyboardKey.f11,
  'F': LogicalKeyboardKey.keyF,
  'Enter': LogicalKeyboardKey.enter,
  'F3': LogicalKeyboardKey.f3,
  'A': LogicalKeyboardKey.keyA,
  'B': LogicalKeyboardKey.keyB,
  'T': LogicalKeyboardKey.keyT,
  'Up': LogicalKeyboardKey.arrowUp,
  'Down': LogicalKeyboardKey.arrowDown,
  // As typed on a US layout: + is the = key's (with Shift, which the
  // reader does not need).
  '+': LogicalKeyboardKey.equal,
  '-': LogicalKeyboardKey.minus,
  '0': LogicalKeyboardKey.digit0,
};

/// Usage: When I press {'End'}
Future<void> iPress(WidgetTester tester, String key) async {
  await tester.sendKeyEvent(_keys[key]!);
  await tester.pumpAndSettle();
}
