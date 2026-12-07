import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/core/window.dart';

import 'world.dart';

/// Usage: And the phone turns freely
Future<void> thePhoneTurnsFreely(WidgetTester tester) async {
  expect(app.window.hold, ScreenHold.free);
}
