import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/offline/application/watch_log_controller.dart';
import 'package:lighthouse/features/server/application/connection_controller.dart';

import 'world.dart';

/// Usage: When the server is back
///
/// It answers again, and the app finds out (an API call found nothing and
/// the probe agreed, then a call goes through).
Future<void> theServerIsBack(WidgetTester tester) async {
  final connection = app.containerOf(tester).read(connectionProvider.notifier);
  app.serverUp = false;
  connection.report(reachable: false);
  await tester.pump();
  app
    ..playback.stopFailure = null
    ..watch.failure = null
    ..serverUp = true;
  connection.report(reachable: true);
  await tester.pumpAndSettle();
  final log = app.containerOf(tester).read(watchLogProvider).value!;
  expect(log.changes, isEmpty);
}
