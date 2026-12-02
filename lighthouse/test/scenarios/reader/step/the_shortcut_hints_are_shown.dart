import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';

/// Usage: Then the shortcut hints are shown
///
/// The keys over the screen's edges, and the islands shown.
Future<void> theShortcutHintsAreShown(WidgetTester tester) async {
  expect(find.byKey(ReaderScreen.hints), findsOneWidget);
}
