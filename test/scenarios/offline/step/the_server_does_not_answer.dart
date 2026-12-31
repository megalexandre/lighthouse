import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/core/failure.dart';

import '../../../support/fakes.dart';
import 'world.dart';

/// Usage: And the server does not answer
Future<void> theServerDoesNotAnswer(WidgetTester tester) async {
  const down = ServerUnreachable(testUrl);
  app
    ..serverUp = false
    ..auth.checkFailure = down
    ..watch.failure = down
    ..playback.failures['setPlayed'] = down;
}
