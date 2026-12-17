import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/player/presentation/player_screen.dart';

import 'world.dart';

/// Usage: Then {'3. Episode 3'} is in the panel's slot
///
/// The episode the wheel came to rest on: its row in the middle of the
/// slot.
Future<void> isInThePanelsSlot(WidgetTester tester, String title) async {
  final slot = tester.getCenter(find.byKey(PlayerScreen.panelSlot)).dy;
  final row = tester.getCenter(panelRow(title)).dy;
  expect((row - slot).abs(), lessThan(1), reason: '$title is at $row');
}
