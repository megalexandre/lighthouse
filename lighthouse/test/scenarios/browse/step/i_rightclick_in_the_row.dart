import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: When I right-click {'Test Movie'} in the {'Continue watching'} row
///
/// Its card, with the mouse.
Future<void> iRightclickInTheRow(
  WidgetTester tester,
  String name,
  String title,
) async {
  await tester.tap(
    find.descendant(
      of: await rowOnScreen(tester, title),
      matching: cardOf(name),
    ),
    buttons: kSecondaryMouseButton,
    kind: PointerDeviceKind.mouse,
  );
  await tester.pumpAndSettle();
}
