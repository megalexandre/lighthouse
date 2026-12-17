import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Then the pause screen offers {'Episode 2, Episode 3'}
///
/// What it offers next (episodes or chapters), by name, in order; {''}:
/// nothing.
Future<void> thePauseScreenOffers(WidgetTester tester, String names) async {
  expect(pauseScreenOffers().join(', '), names);
}
