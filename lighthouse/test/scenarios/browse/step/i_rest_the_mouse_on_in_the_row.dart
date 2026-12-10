import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';

import 'world.dart' as world;

/// Usage: When I rest the mouse on {'Test Movie'} in the {'Continue watching'} row
///
/// On its card in that row of home (the item may be in another row too).
Future<void> iRestTheMouseOnInTheRow(
  WidgetTester tester,
  String name,
  String title,
) async {
  final card = find.descendant(
    of: await world.rowOnScreen(tester, title),
    matching: world.cardOf(name),
  );
  var mouse = world.mouse;
  if (mouse == null) {
    mouse = world.mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    addTearDown(() {
      world.mouse = null;
      return mouse!.removePointer();
    });
    await mouse.addPointer(location: Offset.zero);
  }
  await mouse.moveTo(tester.getCenter(card));
  await tester.pump();
}
