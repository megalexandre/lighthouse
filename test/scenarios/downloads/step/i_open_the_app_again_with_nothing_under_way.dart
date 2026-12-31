import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/router.dart';

import 'world.dart';

/// Usage: When I open the app again, with nothing under way
///
/// The engine forgot what it was doing: the process was killed.
Future<void> iOpenTheAppAgainWithNothingUnderWay(WidgetTester tester) async {
  app.downloadEngine.requests.clear();
  await app.open(tester, Routes.home);
}
