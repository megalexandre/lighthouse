import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/page_zoom.dart';

/// Usage: When I drag the zoomed page {800} px to the left
///
/// From the right of the view it shows in (the page itself is larger), 40
/// px a frame, then a still moment before letting go.
Future<void> iDragTheZoomedPagePxToTheLeft(
  WidgetTester tester,
  int distance,
) async {
  final area = tester.getRect(find.byType(ZoomedView));
  const step = 40.0;
  const frame = Duration(microseconds: 16667);
  final gesture = await tester.startGesture(
    Offset(area.left + area.width * 0.9, area.center.dy),
  );
  for (var moved = 0.0; moved < distance; moved += step) {
    await gesture.moveBy(const Offset(-step, 0));
    await tester.pump(frame);
  }
  await tester.pump(const Duration(milliseconds: 200));
  await gesture.up();
  await tester.pumpAndSettle();
}
