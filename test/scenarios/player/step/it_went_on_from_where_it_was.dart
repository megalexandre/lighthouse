import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: And it went on from where it was
///
/// Another stream, opened where the one before had got to; the server
/// heard of both.
Future<void> itWentOnFromWhereItWas(WidgetTester tester) async {
  expect(app.engine.opened.length, greaterThan(1));
  final left = app.playback.stopped.last.positionTicks;
  expect(app.engine.openedStart!.inMicroseconds * 10, left);
  expect(app.playback.started, hasLength(app.engine.opened.length));
}
