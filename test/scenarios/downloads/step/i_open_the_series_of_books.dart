import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/router.dart';

import '../../../support/fakes.dart';
import 'world.dart';

/// Usage: When I open the series of books
///
/// Its folder, as from its card.
Future<void> iOpenTheSeriesOfBooks(WidgetTester tester) async {
  await app.open(tester, Routes.library(TestItems.testSeries.id));
}
