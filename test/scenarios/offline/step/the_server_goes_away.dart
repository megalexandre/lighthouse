import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/server/application/connection_controller.dart';

import 'the_server_does_not_answer.dart';
import 'world.dart';

/// Usage: And the server goes away
///
/// The app learns of it as a failed call tells it.
Future<void> theServerGoesAway(WidgetTester tester) async {
  await theServerDoesNotAnswer(tester);
  app
      .containerOf(tester)
      .read(connectionProvider.notifier)
      .report(reachable: false);
  await tester.pumpAndSettle();
}
