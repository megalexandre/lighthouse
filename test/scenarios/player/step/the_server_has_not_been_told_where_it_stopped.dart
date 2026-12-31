import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/offline/application/watch_log_controller.dart';

import 'world.dart';

/// Usage: Then the server has not been told where it stopped
///
/// The app keeps the place for later.
Future<void> theServerHasNotBeenToldWhereItStopped(WidgetTester tester) async {
  expect(app.playback.stopped, isEmpty);
  final log = app.containerOf(tester).read(watchLogProvider).value!;
  expect(log.changes, hasLength(1));
}
