import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: When I long-press {'Test Movie'} in the {'Continue watching'} row
///
/// Its card in that row of home, with a finger.
Future<void> iLongpressInTheRow(
  WidgetTester tester,
  String name,
  String title,
) async {
  await tester.longPress(
    find.descendant(
      of: await rowOnScreen(tester, title),
      matching: cardOf(name),
    ),
  );
  await tester.pumpAndSettle();
}
