import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Then the TV closes the app
///
/// On a Samsung TV: the app asked the TV to close it, once.
Future<void> theTvClosesTheApp(WidgetTester tester) async {
  expect(app.tizen!.exits, 1);
}
