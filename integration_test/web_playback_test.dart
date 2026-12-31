// The web build in Chrome against the test server: what only a browser
// does differently (hls.js, <video> without headers). Run by
// tool/web_test.sh through `flutter drive`; tool/check.sh leaves web_*
// files out of the desktop's integration run. (Here, not in a folder of
// their own: the web compiler only reads files under the test's folder.)
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:jellyfin_test_server/jellyfin_test_server.dart';
import 'package:lighthouse/api/models/playback_report.dart';
import 'package:lighthouse/core/platform.dart';
import 'package:lighthouse/features/home/presentation/home_screen.dart';
import 'package:lighthouse/features/item/presentation/item_screen.dart';
import 'package:lighthouse/features/player/application/player_controller.dart';
import 'package:lighthouse/features/player/data/player_engine.dart';
import 'package:lighthouse/features/player/presentation/player_screen.dart';
import 'package:lighthouse/features/streaming/data/network_probe.dart';
import 'package:lighthouse/features/streaming/domain/buffer_plan.dart';
import 'package:web/web.dart' as web;

import 'features/step/i_am_signed_in_as_a_new_user.dart';
import 'features/step/i_pause_after_seconds_and_leave_the_player.dart';
import 'features/step/i_switch_the_audio_to_portuguese.dart';
import 'features/step/i_turn_on_the_external_portuguese_subtitle.dart';
import 'features/step/navigation.dart';
import 'features/step/resume_starts_the_movie_there.dart';
import 'features/step/world.dart' as world;
import 'support/app.dart';
import 'support/player.dart';

/// Home → [library] → [name]'s page → Play, until the player plays or
/// says why it cannot.
Future<void> play(WidgetTester tester, String name, String library) async {
  await openFromLibrary(tester, library, name);
  final button = onScreen(ItemScreen, find.byKey(ItemScreen.playButton));
  await waitFor(tester, button);
  await tapOn(tester, button);
  await waitUntil(
    tester,
    () =>
        find.byKey(PlayerScreen.positionText).evaluate().isNotEmpty ||
        playerError(tester) != null,
    reason: 'the player to start',
    timeout: const Duration(seconds: 40),
  );
  final error = playerError(tester);
  if (error != null) fail('the player could not start: $error');
}

/// The <video>, once it is on the page: only when its size is known, which
/// can be after the player shows its position.
Future<web.HTMLVideoElement> videoOnThePage(WidgetTester tester) async {
  web.Element? video() => web.document.querySelector('video');
  await waitUntil(
    tester,
    () => video() != null,
    reason: 'the <video> on the page',
  );
  return video()! as web.HTMLVideoElement;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async => world.server = await TestServer.start());

  testWidgets('runs in a browser', (tester) async {
    expect(onWeb, isTrue);
  });

  testWidgets('signed in, home shows the libraries', (tester) async {
    await signInAsANewUser(tester);
    expect(find.text('Movies'), findsWidgets);
  });

  testWidgets('a movie in an MKV plays: transcoded to HLS, through hls.js', (
    tester,
  ) async {
    await signInAsANewUser(tester);
    await play(tester, Fixtures.testMovie, 'Movies');
    final session = playerSession(tester);
    expect(session.plan.method, PlayMethod.transcode);
    expect(session.plan.url.path, endsWith('/master.m3u8'));
    await waitUntil(
      tester,
      () => shownPosition(tester) >= const Duration(seconds: 2),
      reason: 'the movie to play 2 s',
      timeout: const Duration(seconds: 30),
    );
    expect(find.byKey(PlayerScreen.positionText), findsOneWidget);
  });

  testWidgets('the network to the server can be measured', (tester) async {
    await signInAsANewUser(tester);
    final probe = ProviderScope.containerOf(
      tester.element(find.byType(HomeScreen)),
    ).read(networkProbeProvider);
    final measured = await probe.measure();
    expect(measured?.bitsPerSecond, greaterThan(1000000));
  });

  testWidgets('hls.js loads as far ahead as the plan says', (tester) async {
    await signInAsANewUser(tester);
    await play(tester, Fixtures.testMovie, 'Movies');
    final session = playerSession(tester);
    final engine = session.engine;
    // The app's plan: more than the 10 s movie has, so all of it.
    await loadsAllOf(tester, engine);
    await engine.open(
      session.plan.url,
      buffer: const BufferPlan(
        ahead: Duration(seconds: 2),
        budget: BufferBudget.browser,
      ),
    );
    await engine.pause();
    // hls.js, not the browser's own HLS, which takes no limit.
    // (The page gets the <video> a few frames after the stream opens.)
    web.HTMLVideoElement? video() =>
        web.document.querySelector('video') as web.HTMLVideoElement?;
    await waitUntil(
      tester,
      () => video()?.currentSrc.isNotEmpty ?? false,
      reason: 'the <video> on the page',
    );
    expect(video()!.currentSrc, startsWith('blob:'));
    // It loads whole segments, 3 s each.
    await loadsNoMoreThan(tester, engine, const Duration(seconds: 8));
  });

  testWidgets('another audio track, a new stream, keeps the speed', (
    tester,
  ) async {
    await signInAsANewUser(tester);
    await play(tester, Fixtures.testMovie, 'Movies');
    final video = await videoOnThePage(tester);
    final before = playerSession(tester);
    await before.engine.setRate(1.5);
    final other = before.plan.audioStreams.firstWhere(
      (s) => s.index != before.audioStreamIndex,
    );
    final screen = tester.element(find.byType(PlayerScreen));
    final request = tester
        .widget<PlayerScreen>(find.byType(PlayerScreen))
        .request;
    await ProviderScope.containerOf(screen)
        .read(playerControllerProvider(request).notifier)
        .selectAudio(other.index);
    expect(playerSession(tester).audioStreamIndex, other.index);
    expect(playerSession(tester).plan.url, isNot(before.plan.url));
    expect(video.playbackRate, 1.5);
  });

  testWidgets('an MP3 plays as it is, the token in its URL', (tester) async {
    await signInAsANewUser(tester);
    await play(tester, Fixtures.testAlbum, 'Music');
    final session = playerSession(tester);
    expect(session.plan.method, PlayMethod.directPlay);
    expect(session.plan.url.queryParameters, contains('api_key'));
    final engine = session.engine as MediaKitEngine;
    await waitUntil(
      tester,
      () => engine.position >= const Duration(seconds: 1),
      reason: 'the song to play 1 s',
      timeout: const Duration(seconds: 30),
    );
  });

  testWidgets('the subtitle file beside the movie shows its lines', (
    tester,
  ) async {
    await signInAsANewUser(tester);
    await play(tester, Fixtures.testMovie, 'Movies');
    await iTurnOnTheExternalPortugueseSubtitle(tester);
    // The Portuguese .srt, as WebVTT on a <track>: its lines from 0.5 s to
    // 9 s, drawn over the video.
    await waitFor(tester, find.textContaining('Português subtitle'));
  });

  testWidgets('another audio track: a stream made with it, playing on '
      'from where it was', (tester) async {
    await signInAsANewUser(tester);
    await play(tester, Fixtures.testMovie, 'Movies');
    await waitUntil(
      tester,
      () => shownPosition(tester) >= const Duration(seconds: 2),
      reason: 'the movie to play 2 s',
    );
    final video = await videoOnThePage(tester);
    final switchedAt = shownPosition(tester);
    await iSwitchTheAudioToPortuguese(tester);
    // On the page all along: the browser pauses a <video> taken off it, and
    // when that came after the new stream had started, it stood still.
    var leftThePage = false;
    await waitUntil(tester, () {
      leftThePage |= !video.isConnected;
      return playerSession(tester).audioStreamIndex == 3;
    }, reason: 'the Portuguese audio');
    expect(leftThePage, isFalse);
    final plan = playerSession(tester).plan;
    expect(plan.method, PlayMethod.transcode);
    expect(
      plan.url.queryParameters.map((k, v) => MapEntry(k.toLowerCase(), v)),
      containsPair('audiostreamindex', '3'),
    );
    // Not back to the start: on from where the old stream was (the place
    // when it was asked for; the old stream plays on while the new one
    // comes). The engine's position: the label stops while the controls
    // are hidden.
    final engine = playerSession(tester).engine;
    final at = engine.position;
    expect(at, greaterThanOrEqualTo(switchedAt - const Duration(seconds: 1)));
    await waitUntil(
      tester,
      () => engine.position > at + const Duration(seconds: 1),
      reason: 'the new stream to play',
      timeout: const Duration(seconds: 30),
    );
  });

  testWidgets('paused half way: Resume starts there (hls.js reads no #t=)', (
    tester,
  ) async {
    await signInAsANewUser(tester);
    await play(tester, Fixtures.testMovie, 'Movies');
    await iPauseAfterSecondsAndLeaveThePlayer(tester, 3);
    world.savedAt = world.pausedAt;
    await resumeStartsTheMovieThere(tester);
  });

  testWidgets("a song in the browser's Media Session: its name, playing, "
      'then paused', (tester) async {
    await signInAsANewUser(tester);
    await play(tester, Fixtures.testAlbum, 'Music');
    final session = web.window.navigator.mediaSession;
    final song = playerSession(tester).item.name;
    await waitUntil(
      tester,
      () =>
          session.metadata?.title == song && session.playbackState == 'playing',
      reason: 'the Media Session to show "$song" playing',
    );
    expect(session.metadata!.album, Fixtures.testAlbum);
    await tapOn(tester, find.byKey(PlayerScreen.playPauseButton));
    await waitUntil(
      tester,
      () => session.playbackState == 'paused',
      reason: 'the Media Session to show it paused',
    );
  });
}
