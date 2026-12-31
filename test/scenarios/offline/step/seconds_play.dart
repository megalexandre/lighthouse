import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: And {600} seconds play
Future<void> secondsPlay(WidgetTester tester, num seconds) async {
  app.engine.advance(Duration(seconds: seconds.toInt()));
  await tester.pump();
  await tester.pump();
}
