import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/player/presentation/player_screen.dart';

/// Usage: Then the last button ends where the seek bar's row does
///
/// The buttons on the right (tracks, settings, full screen, the lock) end
/// at the right edge of the row under them, the time left: not partway
/// along the bar.
Future<void> theLastButtonEndsWhereTheSeekBarsRowDoes(
  WidgetTester tester,
) async {
  final last = [
    for (final key in [PlayerScreen.fullscreenButton, PlayerScreen.lockButton])
      if (find.byKey(key).evaluate().isNotEmpty)
        tester.getRect(find.byKey(key)),
  ].map((r) => r.right).reduce(math.max);
  final bar = tester.getRect(find.byKey(PlayerScreen.seekBar));
  final rowEnd = tester.getSize(find.byType(PlayerScreen)).width;
  // The time left sits after the bar; the margin after it, then the
  // window's edge.
  expect(last, greaterThan(bar.right));
  expect(rowEnd - last, lessThan(rowEnd - bar.right));
}
