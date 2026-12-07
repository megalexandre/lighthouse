import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/core/window.dart';

import 'world.dart';

/// Usage: Then the phone is held upright
///
/// Portrait, however the phone is: the user turned the video.
Future<void> thePhoneIsHeldUpright(WidgetTester tester) async {
  expect(app.window.hold, ScreenHold.upright);
}
