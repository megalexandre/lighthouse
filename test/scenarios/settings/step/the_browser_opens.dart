import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Then the browser opens {'https://example.com/page'}
///
/// The system's, asked by the app.
Future<void> theBrowserOpens(WidgetTester tester, String link) async {
  expect(app.openedLinks, [link]);
}
