import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/router.dart';

import 'world.dart';

/// Usage: And I go to the page of {'Test Movie'}
///
/// In the app as it runs.
Future<void> iGoToThePageOf(WidgetTester tester, String name) async {
  await goTo(tester, Routes.item(itemNamed(name).id));
}
