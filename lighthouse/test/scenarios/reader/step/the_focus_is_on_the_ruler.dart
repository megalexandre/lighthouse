import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Usage: Then the focus is on the ruler
///
/// The chapter ruler at the bottom has the focus.
Future<void> theFocusIsOnTheRuler(WidgetTester tester) async {
  final focused = FocusManager.instance.primaryFocus?.context;
  expect(focused, isNotNull);
  expect(
    find.descendant(
      of: find.byElementPredicate((e) => e == focused),
      matching: find.byKey(ReaderScreen.slider),
    ),
    findsOneWidget,
  );
}
