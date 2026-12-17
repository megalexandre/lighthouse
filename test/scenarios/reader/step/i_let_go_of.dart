import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Usage: When I let go of {'?'}
Future<void> iLetGoOf(WidgetTester tester, String key) async {
  expect(key, '?');
  await tester.sendKeyUpEvent(LogicalKeyboardKey.slash);
  await tester.pumpAndSettle();
}
