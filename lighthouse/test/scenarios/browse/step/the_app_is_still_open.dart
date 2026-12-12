import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Then the app is still open
///
/// On a Samsung TV: the app has not asked the TV to close it.
Future<void> theAppIsStillOpen(WidgetTester tester) async {
  expect(app.tizen!.exits, 0);
}
