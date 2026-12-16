import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';

/// Usage: When I tap the middle
///
/// Of the screen. On a page that zooms, one tap waits to be sure no second
/// is coming (two zoom in) before it shows or hides the bars.
Future<void> iTapTheMiddle(WidgetTester tester) async {
  await tester.tapAt(tester.getRect(find.byType(ReaderScreen)).center);
  await tester.pump(kDoubleTapTimeout);
  await tester.pumpAndSettle();
}
