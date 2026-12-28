import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Then the server may send up to {6} Mbps
Future<void> theServerMaySendUpToMbps(WidgetTester tester, num mbps) async {
  expect(app.playback.limit?.bitrate.bitsPerSecond, mbps * 1000000);
}
