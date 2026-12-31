import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/router.dart';

import 'world.dart';

/// Usage: When I open the app
///
/// A fresh one: only what is on the device survives.
Future<void> iOpenTheApp(WidgetTester tester) async {
  await app.open(tester, Routes.home);
}
