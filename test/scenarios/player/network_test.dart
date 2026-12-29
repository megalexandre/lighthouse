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
import './step/it_plays_for_seconds_loading_in_each.dart';
import './step/only_one_stream_was_opened.dart';
import './step/it_went_on_from_where_it_was.dart';
import './step/the_server_cannot_convert.dart';
import './step/the_network_carries_mbps_after_minutes_paused.dart';
import './step/the_movie_plays_as_a_transcode.dart';
import './step/i_pick_the_speed.dart';
import './step/i_pick_the_quality_in_the_settings_panel.dart';
import './step/it_plays_at_times.dart';
import './step/i_see.dart';
import './step/the_app_runs_on_a.dart';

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
    testWidgets('''The network gets worse: down before the video stops''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''The network gets worse: down before the video stops''');
        await bddSetUp(tester);
        await theNetworkCarriesMbpsAndTheVideosTake(tester, 100, 10);
        await iPlay(tester, 'movie-1');
        await itPlaysForSecondsLoadingInEach(tester, 30, 1);
        await onlyOneStreamWasOpened(tester);
        await itPlaysForSecondsLoadingInEach(tester, 12, 0.5);
        await theServerMaySendUpToMbps(tester, 3.75);
        await theVideoPlaysAs(tester, 'a transcode');
        await itWentOnFromWhereItWas(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The network gets worse: down before the video stops''',
          success,
        );
      }
    });
    testWidgets('''A server that cannot convert: the video plays on''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A server that cannot convert: the video plays on''');
        await bddSetUp(tester);
        await theNetworkCarriesMbpsAndTheVideosTake(tester, 100, 10);
        await theServerCannotConvert(tester);
        await iPlay(tester, 'movie-1');
        await itPlaysForSecondsLoadingInEach(tester, 40, 0.4);
        await onlyOneStreamWasOpened(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A server that cannot convert: the video plays on''',
          success,
        );
      }
    });
    testWidgets('''The network gets worse, but I chose the quality: it stays''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''The network gets worse, but I chose the quality: it stays''');
        await bddSetUp(tester);
        await theNetworkCarriesMbpsAndTheVideosTake(tester, 100, 10);
        await myQualityIs(tester, 'Maximum');
        await iPlay(tester, 'movie-1');
        await itPlaysForSecondsLoadingInEach(tester, 40, 0.4);
        await onlyOneStreamWasOpened(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The network gets worse, but I chose the quality: it stays''',
          success,
        );
      }
    });
    testWidgets('''Up again after a long pause''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Up again after a long pause''');
        await bddSetUp(tester);
        await theNetworkCarriesMbpsAndTheVideosTake(tester, 8, 10);
        await iPlay(tester, 'movie-1');
        await theServerMaySendUpToMbps(tester, 6);
        await theNetworkCarriesMbpsAfterMinutesPaused(tester, 100, 2);
        await theVideoPlaysAs(tester, 'it is');
        await itWentOnFromWhereItWas(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Up again after a long pause''',
          success,
        );
      }
    });
    testWidgets(
        '''Converted for its format: nothing to gain from a better network''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Converted for its format: nothing to gain from a better network''');
        await bddSetUp(tester);
        await theNetworkCarriesMbpsAndTheVideosTake(tester, 100, 10);
        await theMoviePlaysAsATranscode(tester);
        await iPlay(tester, 'movie-1');
        await theNetworkCarriesMbpsAfterMinutesPaused(tester, 400, 2);
        await onlyOneStreamWasOpened(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Converted for its format: nothing to gain from a better network''',
          success,
        );
      }
    });
    testWidgets('''The speed stays when the quality changes''', (tester) async {
      var success = true;
      try {
        await beforeEach('''The speed stays when the quality changes''');
        await bddSetUp(tester);
        await theNetworkCarriesMbpsAndTheVideosTake(tester, 100, 10);
        await iPlay(tester, 'movie-1');
        await iTapTheButton(tester, 'settings');
        await iPickTheSpeed(tester, 1.5);
        await iPickTheQualityInTheSettingsPanel(tester, '4 Mbps');
        await theVideoPlaysAs(tester, 'a transcode');
        await itPlaysAtTimes(tester, 1.5);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The speed stays when the quality changes''',
          success,
        );
      }
    });
    testWidgets('''The quality, from the settings panel''', (tester) async {
      var success = true;
      try {
        await beforeEach('''The quality, from the settings panel''');
        await bddSetUp(tester);
        await theNetworkCarriesMbpsAndTheVideosTake(tester, 100, 10);
        await iPlay(tester, 'movie-1');
        await iPickTheQualityInTheSettingsPanel(tester, '4 Mbps');
        await theServerMaySendUpToMbps(tester, 4);
        await theVideoPlaysAs(tester, 'a transcode');
        await itWentOnFromWhereItWas(tester);
        await iPickTheQualityInTheSettingsPanel(tester, 'Maximum');
        await theServerMaySendAnyBitrate(tester);
        await theVideoPlaysAs(tester, 'it is');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The quality, from the settings panel''',
          success,
        );
      }
    });
    testWidgets(
        '''A quality that changes nothing does not open the video again''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A quality that changes nothing does not open the video again''');
        await bddSetUp(tester);
        await theNetworkCarriesMbpsAndTheVideosTake(tester, 100, 10);
        await iPlay(tester, 'movie-1');
        await iPickTheQualityInTheSettingsPanel(tester, '20 Mbps');
        await onlyOneStreamWasOpened(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A quality that changes nothing does not open the video again''',
          success,
        );
      }
    });
    testWidgets('''The settings panel tells what Automatic came to''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''The settings panel tells what Automatic came to''');
        await bddSetUp(tester);
        await theNetworkCarriesMbpsAndTheVideosTake(tester, 8, 10);
        await iPlay(tester, 'movie-1');
        await iTapTheButton(tester, 'settings');
        await iSee(tester, 'Automatic · 6 Mbps');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The settings panel tells what Automatic came to''',
          success,
        );
      }
    });
    testWidgets('''All the qualities, on a phone on its side''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''All the qualities, on a phone on its side''');
        await bddSetUp(tester);
        await theAppRunsOnA(tester, 'phone on its side');
        await iPlay(tester, 'movie-1');
        await iPickTheQualityInTheSettingsPanel(tester, '420 kbps');
        await theServerMaySendUpToMbps(tester, 0.42);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''All the qualities, on a phone on its side''',
          success,
        );
      }
    });
  });
}
