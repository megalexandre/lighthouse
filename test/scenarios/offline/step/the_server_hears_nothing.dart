import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Then the server hears nothing
///
/// It was asked what it has, and that is newer.
Future<void> theServerHearsNothing(WidgetTester tester) async {
  expect(app.watch.asked, isNotEmpty);
  expect(app.watch.sent, isEmpty);
}
