import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/server/application/connection_controller.dart';

import 'world.dart';

/// Usage: When one call gets no answer while the server is there
///
/// A call failed (a dropped connection, a lost DNS answer) but the server
/// answers the probe that follows.
Future<void> oneCallGetsNoAnswerWhileTheServerIsThere(
  WidgetTester tester,
) async {
  app.serverUp = true;
  app
      .containerOf(tester)
      .read(connectionProvider.notifier)
      .report(reachable: false);
  await tester.pumpAndSettle();
}
