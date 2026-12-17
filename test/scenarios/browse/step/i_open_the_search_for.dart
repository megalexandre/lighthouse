import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/router.dart';

import 'world.dart';

/// Usage: When I open the search for {'test'}
///
/// Straight to the search page, the text in its field.
Future<void> iOpenTheSearchFor(WidgetTester tester, String text) async {
  await app.open(tester, Routes.searchFor(text));
}
