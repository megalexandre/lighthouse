import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/page_zoom.dart';

/// Usage: Then the page is at rest
///
/// Whole, not zoomed in (an EPUB's has no zoom at all).
Future<void> thePageIsAtRest(WidgetTester tester) async {
  final zoomed = find.byType(ZoomedView);
  if (zoomed.evaluate().isEmpty) return;
  expect(tester.widget<ZoomedView>(zoomed).zoom, PageZoom.none);
}
