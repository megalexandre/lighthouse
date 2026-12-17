import 'package:flutter_test/flutter_test.dart';

import '../../../support/remote.dart';

/// Usage: Then the focus is on {'Test Movie'}
///
/// The control with the focus shows that text or tip (a card: its item's
/// name).
Future<void> theFocusIsOn(WidgetTester tester, String name) async {
  expect(focusedLabels(), contains(name));
}
