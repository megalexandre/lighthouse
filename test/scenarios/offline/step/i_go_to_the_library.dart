import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/router.dart';

import 'world.dart';

/// Usage: And I go to the {'Movies'} library
Future<void> iGoToTheLibrary(WidgetTester tester, String name) async {
  await goTo(tester, Routes.library(itemNamed(name).id));
}
