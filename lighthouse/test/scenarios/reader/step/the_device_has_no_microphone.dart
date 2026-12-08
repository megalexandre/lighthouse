import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: And the device has no microphone
///
/// As most TVs, and some tablets: the app is told so when it starts.
Future<void> theDeviceHasNoMicrophone(WidgetTester tester) async {
  app.microphone = false;
}
