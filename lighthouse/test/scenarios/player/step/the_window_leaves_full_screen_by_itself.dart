import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: When the window leaves full screen by itself
///
/// As Esc does in a browser, which never reaches the app.
Future<void> theWindowLeavesFullScreenByItself(WidgetTester tester) async {
  app.window.leaveByItself();
  await tester.pump();
}
