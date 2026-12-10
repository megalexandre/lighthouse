import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/home/presentation/floating_top_bar.dart';

/// Usage: And More shows {'Library 12'}
///
/// The name of the library open, in place of its own.
Future<void> moreShows(WidgetTester tester, String label) async {
  expect(
    find.descendant(
      of: find.byKey(FloatingTopBar.moreTab),
      matching: find.text(label),
    ),
    findsOneWidget,
  );
}
