import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';
import 'package:lighthouse/features/reader/presentation/search_palette.dart';

/// Usage: When I search the book for {'chapter'}
///
/// Ctrl+F, the words typed, and the pause after them that starts the
/// search.
Future<void> iSearchTheBookFor(WidgetTester tester, String words) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(ReaderScreen.searchField), words);
  await tester.pump(SearchPalette.pause);
  await tester.pumpAndSettle();
}
