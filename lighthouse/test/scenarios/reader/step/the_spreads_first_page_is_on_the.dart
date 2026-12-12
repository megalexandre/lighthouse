import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';

/// Usage: And the spread's first page is on the {'right'}
///
/// Two pages side by side: the one read first ('left' in a western book,
/// 'right' in a manga).
Future<void> theSpreadsFirstPageIsOnThe(
  WidgetTester tester,
  String side,
) async {
  final first = tester.getCenter(find.byKey(ReaderScreen.leftPage));
  final second = tester.getCenter(find.byKey(ReaderScreen.pages));
  expect(side == 'right' ? first.dx > second.dx : first.dx < second.dx, isTrue);
}
