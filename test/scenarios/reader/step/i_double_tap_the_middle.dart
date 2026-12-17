import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';

/// Usage: When I double tap the middle
///
/// Of the screen, two taps a moment apart.
Future<void> iDoubleTapTheMiddle(WidgetTester tester) async {
  final middle = tester.getRect(find.byType(ReaderScreen)).center;
  await tester.tapAt(middle);
  await tester.pump(const Duration(milliseconds: 100));
  await tester.tapAt(middle);
  await tester.pumpAndSettle();
}
