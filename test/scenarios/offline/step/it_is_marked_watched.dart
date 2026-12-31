import 'package:flutter_test/flutter_test.dart';

/// Usage: Then it is marked watched
Future<void> itIsMarkedWatched(WidgetTester tester) async {
  expect(find.byTooltip('Mark as unwatched'), findsOneWidget);
}
