import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/page_zoom.dart';

/// Usage: Then the page is zoomed in
Future<void> thePageIsZoomedIn(WidgetTester tester) async {
  expect(
    tester.widget<ZoomedView>(find.byType(ZoomedView)).zoom.zoomed,
    isTrue,
  );
}
