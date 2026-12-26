import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Then the network was measured {1} times
Future<void> theNetworkWasMeasuredTimes(WidgetTester tester, num times) async {
  expect(app.network.measured, times);
}
