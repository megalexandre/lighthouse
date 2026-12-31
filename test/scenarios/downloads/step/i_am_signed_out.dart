import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Then I am signed out
Future<void> iAmSignedOut(WidgetTester tester) async {
  expect(app.auth.loggedOut, hasLength(1));
}
