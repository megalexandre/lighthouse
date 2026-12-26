import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: And at most {120} seconds of it are loaded ahead
Future<void> atMostSecondsOfItAreLoadedAhead(
  WidgetTester tester,
  num seconds,
) async {
  expect(app.engine.openedBuffer?.ahead, Duration(seconds: seconds.toInt()));
}
