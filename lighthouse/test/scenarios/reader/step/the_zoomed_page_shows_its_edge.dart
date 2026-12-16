import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/page_zoom.dart';

/// Usage: Then the zoomed page shows its {'right'} edge
///
/// 'left' or 'right': zoomed in, moved as far that way as it goes.
Future<void> theZoomedPageShowsItsEdge(WidgetTester tester, String side) async {
  final view = find.byType(ZoomedView);
  final zoom = tester.widget<ZoomedView>(view).zoom;
  final size = tester.getSize(view);
  expect(zoom.zoomed, isTrue);
  expect(side == 'left' ? zoom.atLeft(size) : zoom.atRight(size), isTrue);
}
