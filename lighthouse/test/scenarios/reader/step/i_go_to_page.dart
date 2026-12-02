import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';

/// Usage: When I go to page {'50%'}
///
/// G, then the page (or a percentage) typed in its dialog, and Go.
Future<void> iGoToPage(WidgetTester tester, String page) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.keyG);
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(ReaderScreen.goToPageField), page);
  await tester.tap(find.byKey(ReaderScreen.goToPageButton));
  await tester.pumpAndSettle();
}
