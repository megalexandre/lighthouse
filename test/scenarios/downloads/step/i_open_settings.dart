import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/router.dart';

import 'world.dart';

/// Usage: When I open Settings
Future<void> iOpenSettings(WidgetTester tester) async {
  await app.open(tester, Routes.settings);
}
