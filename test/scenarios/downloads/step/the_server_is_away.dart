import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/core/failure.dart';
import 'package:lighthouse/features/server/application/connection_controller.dart';

import '../../../support/fakes.dart';
import 'world.dart';

/// Usage: And the server is away
///
/// As a failed call tells it.
Future<void> theServerIsAway(WidgetTester tester) async {
  app
    ..serverUp = false
    ..downloadSource.failure = const ServerUnreachable(testUrl);
  app
      .containerOf(tester)
      .read(connectionProvider.notifier)
      .report(reachable: false);
  await tester.pumpAndSettle();
}
