import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: When I tap {'Test Movie'} in the {'Continue watching'} row
///
/// The card with that text, in that row of home.
Future<void> iTapInTheRow(
  WidgetTester tester,
  String text,
  String title,
) async {
  await tester.tap(
    find.descendant(
      of: await rowOnScreen(tester, title),
      matching: find.text(text),
    ),
  );
  await tester.pumpAndSettle();
}
