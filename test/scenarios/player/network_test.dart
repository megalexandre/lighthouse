// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import './hook/hooks.dart';
import './step/the_app_is_signed_in.dart';
import './step/the_network_carries_mbps_and_the_videos_take.dart';
import './step/i_play.dart';
import './step/at_most_seconds_of_it_are_loaded_ahead.dart';
import './step/it_plays_once_seconds_are_loaded.dart';
import './step/is_playing.dart';
import './step/the_network_was_measured_times.dart';
import './step/i_tap_the_button.dart';
import './step/i_open_the_page_of.dart';
import './step/the_server_may_send_up_to_mbps.dart';
import './step/the_video_plays_as.dart';
import './step/my_quality_is.dart';
import './step/the_server_may_send_any_bitrate.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''The network''', () {
    Future<void> bddSetUp(WidgetTester tester) async {
      await theAppIsSignedIn(tester);
    }

    Future<void> beforeEach(String title, [List<String>? tags]) async {
      await Hooks.beforeEach(title, tags);
    }

    Future<void> afterEach(String title, bool success,
        [List<String>? tags]) async {
      await Hooks.afterEach(title, success, tags);
    }

    testWidgets('''Plenty of network: a minute ahead, at once''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''Plenty of network: a minute ahead, at once''');
        await bddSetUp(tester);
        await theNetworkCarriesMbpsAndTheVideosTake(tester, 100, 10);
        await iPlay(tester, 'movie-1');
        await atMostSecondsOfItAreLoadedAhead(tester, 60);
        await itPlaysOnceSecondsAreLoaded(tester, 0);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Plenty of network: a minute ahead, at once''',
          success,
        );
      }
    });
    testWidgets('''Hardly enough: five minutes ahead, a little of it first''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Hardly enough: five minutes ahead, a little of it first''');
        await bddSetUp(tester);
        await theNetworkCarriesMbpsAndTheVideosTake(tester, 15, 10);
        await iPlay(tester, 'movie-1');
        await atMostSecondsOfItAreLoadedAhead(tester, 300);
        await itPlaysOnceSecondsAreLoaded(tester, 5);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Hardly enough: five minutes ahead, a little of it first''',
          success,
        );
      }
    });
    testWidgets(
        '''The network cannot be measured: the video plays all the same''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''The network cannot be measured: the video plays all the same''');
        await bddSetUp(tester);
        await iPlay(tester, 'movie-1');
        await isPlaying(tester, 'movie-1');
        await atMostSecondsOfItAreLoadedAhead(tester, 120);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The network cannot be measured: the video plays all the same''',
          success,
        );
      }
    });
    testWidgets('''A song does not wait for it''', (tester) async {
      var success = true;
      try {
        await beforeEach('''A song does not wait for it''');
        await bddSetUp(tester);
        await theNetworkCarriesMbpsAndTheVideosTake(tester, 15, 10);
        await iPlay(tester, 'album-1');
        await theNetworkWasMeasuredTimes(tester, 0);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A song does not wait for it''',
          success,
        );
      }
    });
    testWidgets('''The next video goes by the last measure''', (tester) async {
      var success = true;
      try {
        await beforeEach('''The next video goes by the last measure''');
        await bddSetUp(tester);
        await theNetworkCarriesMbpsAndTheVideosTake(tester, 100, 10);
        await iPlay(tester, 'movie-1');
        await iTapTheButton(tester, 'back');
        await iPlay(tester, 'episode-1');
        await theNetworkWasMeasuredTimes(tester, 1);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The next video goes by the last measure''',
          success,
        );
      }
    });
    testWidgets('''The page of a movie measures it, so Play does not wait''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''The page of a movie measures it, so Play does not wait''');
        await bddSetUp(tester);
        await theNetworkCarriesMbpsAndTheVideosTake(tester, 100, 10);
        await iOpenThePageOf(tester, 'movie-1');
        await theNetworkWasMeasuredTimes(tester, 1);
        await iPlay(tester, 'movie-1');
        await theNetworkWasMeasuredTimes(tester, 1);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The page of a movie measures it, so Play does not wait''',
          success,
        );
      }
    });
    testWidgets('''The page of a song does not''', (tester) async {
      var success = true;
      try {
        await beforeEach('''The page of a song does not''');
        await bddSetUp(tester);
        await theNetworkCarriesMbpsAndTheVideosTake(tester, 15, 10);
        await iOpenThePageOf(tester, 'track-1');
        await theNetworkWasMeasuredTimes(tester, 0);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The page of a song does not''',
          success,
        );
      }
    });
    testWidgets('''Automatic: a video that fits plays as it is''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''Automatic: a video that fits plays as it is''');
        await bddSetUp(tester);
        await theNetworkCarriesMbpsAndTheVideosTake(tester, 20, 10);
        await iPlay(tester, 'movie-1');
        await theServerMaySendUpToMbps(tester, 15);
        await theVideoPlaysAs(tester, 'it is');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Automatic: a video that fits plays as it is''',
          success,
        );
      }
    });
    testWidgets('''Automatic: one that does not is converted to what fits''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Automatic: one that does not is converted to what fits''');
        await bddSetUp(tester);
        await theNetworkCarriesMbpsAndTheVideosTake(tester, 8, 10);
        await iPlay(tester, 'movie-1');
        await theServerMaySendUpToMbps(tester, 6);
        await theVideoPlaysAs(tester, 'a transcode');
        await atMostSecondsOfItAreLoadedAhead(tester, 300);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Automatic: one that does not is converted to what fits''',
          success,
        );
      }
    });
    testWidgets('''Maximum: never converted for the network''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Maximum: never converted for the network''');
        await bddSetUp(tester);
        await theNetworkCarriesMbpsAndTheVideosTake(tester, 8, 10);
        await myQualityIs(tester, 'Maximum');
        await iPlay(tester, 'movie-1');
        await theServerMaySendAnyBitrate(tester);
        await theVideoPlaysAs(tester, 'it is');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Maximum: never converted for the network''',
          success,
        );
      }
    });
    testWidgets('''A limit of mine holds, however fast the network''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''A limit of mine holds, however fast the network''');
        await bddSetUp(tester);
        await theNetworkCarriesMbpsAndTheVideosTake(tester, 100, 10);
        await myQualityIs(tester, '4 Mbps');
        await iPlay(tester, 'movie-1');
        await theServerMaySendUpToMbps(tester, 4);
        await theVideoPlaysAs(tester, 'a transcode');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A limit of mine holds, however fast the network''',
          success,
        );
      }
    });
  });
}
