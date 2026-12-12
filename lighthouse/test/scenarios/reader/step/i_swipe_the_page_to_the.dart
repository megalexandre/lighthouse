import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';

/// Usage: And I swipe the page to the {'right'}
///
/// A flick from the other side of the page: to the right from its left
/// part.
Future<void> iSwipeThePageToThe(WidgetTester tester, String side) async {
  final area = tester.getRect(find.byKey(ReaderScreen.pages));
  final right = side == 'right';
  await tester.flingFrom(
    Offset(area.left + area.width * (right ? 0.2 : 0.8), area.center.dy),
    Offset(right ? 600 : -600, 0),
    1500,
  );
  await tester.pumpAndSettle();
}
