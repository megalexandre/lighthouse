import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/player/presentation/player_screen.dart';

/// Usage: When I turn the wheel {'down'} over the episodes
///
/// One notch of the mouse wheel, 'up' or 'down', over the side panel's
/// wheel of episodes.
Future<void> iTurnTheWheelOverTheEpisodes(
  WidgetTester tester,
  String way,
) async {
  final at = tester.getCenter(find.byKey(PlayerScreen.panelSlot));
  final mouse = TestPointer(1, PointerDeviceKind.mouse);
  await tester.sendEventToBinding(mouse.hover(at));
  await tester.sendEventToBinding(
    mouse.scroll(
      Offset(0, switch (way) {
        'up' => -20,
        'down' => 20,
        _ => throw ArgumentError.value(way, 'way', "'up' or 'down'"),
      }),
    ),
  );
  await tester.pumpAndSettle();
}
