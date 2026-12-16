import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/page_zoom.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';

/// Usage: When I pinch the page {'apart'}
///
/// Two fingers on the middle of the page: 'apart' they go from 60 px to
/// 240 px from each other, 'together' the other way.
Future<void> iPinchThePage(WidgetTester tester, String way) async {
  // The view the page shows in: the page itself is larger when zoomed.
  final zoomed = find.byType(ZoomedView);
  final middle = tester.getCenter(
    zoomed.evaluate().isEmpty ? find.byKey(ReaderScreen.pages) : zoomed,
  );
  final apart = way == 'apart';
  final (from, to) = apart ? (30.0, 120.0) : (120.0, 30.0);
  final left = await tester.startGesture(middle - Offset(from, 0), pointer: 7);
  final right = await tester.startGesture(middle + Offset(from, 0), pointer: 8);
  const steps = 10;
  for (var i = 1; i <= steps; i++) {
    final at = from + (to - from) * i / steps;
    await left.moveTo(middle - Offset(at, 0));
    await right.moveTo(middle + Offset(at, 0));
    await tester.pump(const Duration(milliseconds: 16));
  }
  await left.up();
  await right.up();
  await tester.pumpAndSettle();
}
