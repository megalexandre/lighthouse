import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: And it plays once {5} seconds are loaded
Future<void> itPlaysOnceSecondsAreLoaded(
  WidgetTester tester,
  num seconds,
) async {
  expect(
    app.engine.openedBuffer?.startAfter,
    Duration(seconds: seconds.toInt()),
  );
}
