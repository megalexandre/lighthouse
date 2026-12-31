import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Then the server hears {'movie-1'} was left at {600} seconds
///
/// Later than it was watched, and with when that was.
Future<void> theServerHearsWasLeftAtSeconds(
  WidgetTester tester,
  String itemId,
  num seconds,
) async {
  final (id, change) = app.watch.sent.single;
  expect(id, itemId);
  expect(change.position, seconds * ticksPerSecond);
}
