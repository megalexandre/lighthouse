import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Then the server is told to forget where {'Test Movie'} was left
///
/// Its place is cleared: the server lists in Continue watching what has
/// one.
Future<void> theServerIsToldToForgetWhereWasLeft(
  WidgetTester tester,
  String name,
) async {
  expect(app.playback.positions[itemNamed(name).id], Duration.zero);
}
