import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Then the server hears {'Test Movie'} was left at {600} seconds
Future<void> theServerHearsWasLeftAtSeconds(
  WidgetTester tester,
  String name,
  num seconds,
) async {
  final (id, change) = app.watch.sent.single;
  expect(id, itemNamed(name).id);
  expect(change.position, seconds * ticksPerSecond);
}
