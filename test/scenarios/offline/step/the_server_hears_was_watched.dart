import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Then the server hears {'Test Movie'} was watched
Future<void> theServerHearsWasWatched(WidgetTester tester, String name) async {
  final (id, change) = app.watch.sent.single;
  expect(id, itemNamed(name).id);
  expect(change.played, isTrue);
}
