import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Then the mouse cursor is {'grab'}
///
/// The one the mouse shows where it is: {'basic'}, {'grab'} (an open hand)
/// or {'grabbing'} (a closed one).
Future<void> theMouseCursorIs(WidgetTester tester, String cursor) async {
  expect(
    RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(mouseDevice),
    switch (cursor) {
      'grab' => SystemMouseCursors.grab,
      'grabbing' => SystemMouseCursors.grabbing,
      _ => SystemMouseCursors.basic,
    },
  );
}
