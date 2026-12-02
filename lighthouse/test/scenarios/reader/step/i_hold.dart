import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Usage: When I hold {'?'}
///
/// The key goes down and stays down (see "I let go of").
Future<void> iHold(WidgetTester tester, String key) async {
  expect(key, '?');
  // Shift and the / key, on a US keyboard: the key is /, what it types ?.
  await tester.sendKeyDownEvent(LogicalKeyboardKey.slash, character: '?');
  await tester.pumpAndSettle();
}
