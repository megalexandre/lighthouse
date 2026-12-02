import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';

/// Usage: Then the shortcut hints are hidden
Future<void> theShortcutHintsAreHidden(WidgetTester tester) async {
  expect(find.byKey(ReaderScreen.hints), findsNothing);
}
