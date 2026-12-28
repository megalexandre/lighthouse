import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Then the server may send any bitrate
Future<void> theServerMaySendAnyBitrate(WidgetTester tester) async {
  expect(app.playback.prepareCalls, isNotEmpty);
  expect(app.playback.limit, isNull);
}
