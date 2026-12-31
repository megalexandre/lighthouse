import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: And it plays to its end
Future<void> itPlaysToItsEnd(WidgetTester tester) async {
  // The fake's is shorter than the library says.
  app.engine
    ..duration = const Duration(minutes: 92)
    ..finish();
  await tester.pumpAndSettle();
}
