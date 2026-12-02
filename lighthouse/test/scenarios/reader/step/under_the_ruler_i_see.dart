import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Usage: Then under the ruler I see {'Chapter One · 1 min left'}
///
/// The chapter, and what is left of it.
Future<void> underTheRulerISee(WidgetTester tester, String text) async {
  expect(
    tester.widget<Text>(find.byKey(ReaderScreen.chapterLeftText)).data,
    text,
  );
}
