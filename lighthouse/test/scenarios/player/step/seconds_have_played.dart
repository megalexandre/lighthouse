import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: And {42} seconds have played
Future<void> secondsHavePlayed(WidgetTester tester, num seconds) async {
  app.engine.advance(Duration(seconds: seconds.toInt()));
  // Two frames: what listens to the position through a transformed stream
  // (the side panel's chapter playing) hears it a frame late.
  await tester.pump();
  await tester.pump();
}
