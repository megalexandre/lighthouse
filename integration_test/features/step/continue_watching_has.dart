import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/home/presentation/home_screen.dart';

import '../../support/app.dart';

/// Usage: Then Continue watching has {'Test Movie (2020)'}
///
/// The row on home.
Future<void> continueWatchingHas(WidgetTester tester, String name) async {
  await waitFor(
    tester,
    find.descendant(
      of: find.byKey(HomeScreen.resumeRow),
      matching: find.text(name),
    ),
  );
}
