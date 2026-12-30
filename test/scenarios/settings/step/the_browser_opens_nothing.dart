import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Then the browser opens nothing
Future<void> theBrowserOpensNothing(WidgetTester tester) async {
  expect(app.openedLinks, isEmpty);
}
