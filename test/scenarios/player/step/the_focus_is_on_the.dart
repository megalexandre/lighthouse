import 'package:flutter_test/flutter_test.dart';

import '../../../support/remote.dart';
import 'world.dart';

/// Usage: Then the focus is on the {'settings'}
///
/// One of [buttons] (the seek bar too) has the focus.
Future<void> theFocusIsOnThe(WidgetTester tester, String name) async {
  expect(focusIsOn(name), isTrue, reason: 'focused: ${focusedLabels()}');
}
