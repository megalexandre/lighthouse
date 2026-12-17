import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/player/presentation/player_screen.dart';

/// Usage: When I turn the wheel {'down'} over the volume
///
/// One notch, 'up' (away from you) or 'down', over the volume bar.
Future<void> iTurnTheWheelOverTheVolume(WidgetTester tester, String way) async {
  final at = tester.getCenter(find.byKey(PlayerScreen.volumeSlider));
  final mouse = TestPointer(1, PointerDeviceKind.mouse);
  await tester.sendEventToBinding(mouse.hover(at));
  await tester.sendEventToBinding(
    mouse.scroll(
      Offset(0, switch (way) {
        'up' => -100,
        'down' => 100,
        _ => throw ArgumentError.value(way, 'way', "'up' or 'down'"),
      }),
    ),
  );
  await tester.pumpAndSettle();
}
