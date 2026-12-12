import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/player/application/pending_reports.dart';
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
    ..serverUp = true;
  connection.report(reachable: true);
  await tester.pumpAndSettle();
  expect(app.containerOf(tester).read(pendingReportsProvider), isEmpty);
}
