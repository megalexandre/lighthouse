import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/home/presentation/home_screen.dart';

/// Usage: And the carousel's label is {'CONTINUE WATCHING'}
///
/// The word over the title: MOVIE, SERIES or CONTINUE WATCHING.
Future<void> theCarouselsLabelIs(WidgetTester tester, String label) async {
  expect(
    find.descendant(
      of: find.byKey(HomeScreen.hero),
      matching: find.text(label),
    ),
    findsOneWidget,
  );
}
