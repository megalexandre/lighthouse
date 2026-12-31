import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Then downloads use Wi-Fi only
Future<void> downloadsUseWifiOnly(WidgetTester tester) async {
  expect(app.downloadEngine.wifiOnly, isTrue);
}
