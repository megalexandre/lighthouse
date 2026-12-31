import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Then downloads use any network
Future<void> downloadsUseAnyNetwork(WidgetTester tester) async {
  expect(app.downloadEngine.wifiOnly, isFalse);
}
