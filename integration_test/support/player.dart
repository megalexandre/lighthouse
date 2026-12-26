import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/player/application/player_controller.dart';
import 'package:lighthouse/features/player/data/player_engine.dart';
import 'package:lighthouse/features/player/presentation/player_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';

/// What the player's position label shows, as a duration.
Duration shownPosition(WidgetTester tester) {
  final text = tester.widget<Text>(find.byKey(PlayerScreen.positionText));
  final [m, s] = text.data!.split(':').map(int.parse).toList();
  return Duration(minutes: m, seconds: s);
}

/// What the player on screen plays: its plan (how, from where) and engine.
PlayerSession playerSession(WidgetTester tester) {
  final request = tester
      .widget<PlayerScreen>(find.byType(PlayerScreen))
      .request;
  final container = ProviderScope.containerOf(
    tester.element(find.byType(PlayerScreen)),
  );
  return container.read(playerControllerProvider(request)).value!;
}

/// Why the player on screen could not start, if it could not: for a test's
/// failure message (on the web, the browser's console, where the log goes,
/// does not reach the test's output).
Object? playerError(WidgetTester tester) {
  final screen = find.byType(PlayerScreen);
  if (screen.evaluate().isEmpty) return null;
  final request = tester.widget<PlayerScreen>(screen).request;
  return ProviderScope.containerOf(tester.element(screen))
      .read(playerControllerProvider(request))
      .error;
}

/// The mpv engine behind the player on screen, to read its properties.
MediaKitEngine mpvEngine(WidgetTester tester) =>
    playerSession(tester).engine as MediaKitEngine;

/// Waits until mpv's [property] is [expected].
Future<void> mpvShows(
  WidgetTester tester,
  String property,
  String expected,
) async {
  final engine = mpvEngine(tester);
  var last = '';
  final deadline = DateTime.now().add(const Duration(seconds: 10));
  while (DateTime.now().isBefore(deadline)) {
    last = await engine.mpvProperty(property);
    if (last == expected) return;
    await tester.pump(const Duration(milliseconds: 100));
  }
  fail('mpv $property is "$last", expected "$expected"');
}

/// Waits until [engine] has loaded what it plays to the end.
Future<void> loadsAllOf(WidgetTester tester, PlayerEngine engine) => waitUntil(
  tester,
  () =>
      engine.duration > Duration.zero &&
      engine.buffer > engine.duration - const Duration(seconds: 1),
  reason: 'the whole of it to load',
  timeout: const Duration(seconds: 30),
);

/// Checks that [engine], paused, loads something but stops before [limit]
/// (a position in the media), given time to go past it.
Future<void> loadsNoMoreThan(
  WidgetTester tester,
  PlayerEngine engine,
  Duration limit,
) async {
  await waitUntil(
    tester,
    () => engine.buffer > Duration.zero && engine.buffer < limit,
    reason: 'the start of it to load',
  );
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    expect(engine.buffer, lessThan(limit));
  }
}
