import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/router.dart';

import 'world.dart';

/// Usage: And I search for {'movie'}
Future<void> iSearchFor(WidgetTester tester, String term) async {
  await goTo(tester, Routes.searchFor(term));
}
