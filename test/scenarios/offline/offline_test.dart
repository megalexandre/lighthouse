// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import './hook/hooks.dart';
import './step/the_app_is_signed_in.dart';
import './step/is_on_this_device.dart';
import './step/i_open_the_app.dart';
import './step/the_server_goes_away.dart';
import './step/i_see_the_strip.dart';
import './step/home_shows_only.dart';
import './step/the_server_is_back.dart';
import './step/there_is_no_strip.dart';
import './step/home_shows.dart';
import './step/the_server_does_not_answer.dart';
import './step/i_search_for.dart';
import './step/i_see.dart';
import './step/i_do_not_see.dart';
import './step/i_go_to_the_page_of.dart';
import './step/i_play.dart';
import './step/it_plays_to_its_end.dart';
import './step/plays_from_this_device.dart';
import './step/seconds_play.dart';
import './step/i_leave_the_player.dart';
import './step/the_server_hears_was_left_at_seconds.dart';
import './step/the_server_hears_was_watched.dart';
import './step/is_watched_on_another_device.dart';
import './step/the_server_hears_nothing.dart';
import './step/i_mark_it_watched.dart';
import './step/it_is_marked_watched.dart';
import './step/the_server_has_left_at_seconds.dart';
import './step/i_go_to_the_library.dart';
import './step/i_tap_among_my_media.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''Without a connection''', () {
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

    testWidgets('''Home turns to the downloads, and back''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Home turns to the downloads, and back''');
        await bddSetUp(tester);
        await isOnThisDevice(tester, 'Test Movie');
        await isOnThisDevice(tester, 'Test Comic');
        await iOpenTheApp(tester);
        await theServerGoesAway(tester);
        await iSeeTheStrip(tester, 'No connection');
        await homeShowsOnly(tester, 'Test Movie, Test Comic');
        await theServerIsBack(tester);
        await thereIsNoStrip(tester);
        await homeShows(tester, 'HEVC Movie');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Home turns to the downloads, and back''',
          success,
        );
      }
    });
    testWidgets('''The app opens without the server''', (tester) async {
      var success = true;
      try {
        await beforeEach('''The app opens without the server''');
        await bddSetUp(tester);
        await isOnThisDevice(tester, 'Test Movie');
        await theServerDoesNotAnswer(tester);
        await iOpenTheApp(tester);
        await iSeeTheStrip(tester, 'No connection');
        await homeShowsOnly(tester, 'Test Movie');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The app opens without the server''',
          success,
        );
      }
    });
    testWidgets(
        '''With nothing downloaded, the screen stays and the app keeps trying''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''With nothing downloaded, the screen stays and the app keeps trying''');
        await bddSetUp(tester);
        await iOpenTheApp(tester);
        await theServerGoesAway(tester);
        await homeShows(tester, 'HEVC Movie');
        await iSeeTheStrip(tester, 'Can\'t reach Test Server. Trying again…');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''With nothing downloaded, the screen stays and the app keeps trying''',
          success,
        );
      }
    });
    testWidgets('''Search looks among the downloads''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Search looks among the downloads''');
        await bddSetUp(tester);
        await isOnThisDevice(tester, 'Test Movie');
        await iOpenTheApp(tester);
        await theServerGoesAway(tester);
        await iSearchFor(tester, 'movie');
        await iSee(tester, 'Test Movie');
        await iDoNotSee(tester, 'HEVC Movie');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Search looks among the downloads''',
          success,
        );
      }
    });
    testWidgets('''What was not downloaded says so''', (tester) async {
      var success = true;
      try {
        await beforeEach('''What was not downloaded says so''');
        await bddSetUp(tester);
        await isOnThisDevice(tester, 'Test Movie');
        await iOpenTheApp(tester);
        await theServerGoesAway(tester);
        await iGoToThePageOf(tester, 'HEVC Movie');
        await iSee(tester,
            'You are offline, and this was not downloaded to this device.');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''What was not downloaded says so''',
          success,
        );
      }
    });
    testWidgets('''The next episode is the next one downloaded''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''The next episode is the next one downloaded''');
        await bddSetUp(tester);
        await isOnThisDevice(tester, 'Episode 1');
        await isOnThisDevice(tester, 'Episode 3');
        await iOpenTheApp(tester);
        await theServerGoesAway(tester);
        await iPlay(tester, 'Episode 1');
        await itPlaysToItsEnd(tester);
        await playsFromThisDevice(tester, 'Episode 3');
        await thereIsNoStrip(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The next episode is the next one downloaded''',
          success,
        );
      }
    });
    testWidgets(
        '''The place of a video outlives the app, and reaches the server''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''The place of a video outlives the app, and reaches the server''');
        await bddSetUp(tester);
        await isOnThisDevice(tester, 'Test Movie');
        await iOpenTheApp(tester);
        await theServerGoesAway(tester);
        await iPlay(tester, 'Test Movie');
        await secondsPlay(tester, 600);
        await iLeaveThePlayer(tester);
        await iOpenTheApp(tester);
        await iGoToThePageOf(tester, 'Test Movie');
        await iSee(tester, 'Resume from 10:00');
        await theServerIsBack(tester);
        await theServerHearsWasLeftAtSeconds(tester, 'Test Movie', 600);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The place of a video outlives the app, and reaches the server''',
          success,
        );
      }
    });
    testWidgets('''A video watched to the end is watched on the server too''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A video watched to the end is watched on the server too''');
        await bddSetUp(tester);
        await isOnThisDevice(tester, 'Test Movie');
        await iOpenTheApp(tester);
        await theServerGoesAway(tester);
        await iPlay(tester, 'Test Movie');
        await itPlaysToItsEnd(tester);
        await theServerIsBack(tester);
        await theServerHearsWasWatched(tester, 'Test Movie');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A video watched to the end is watched on the server too''',
          success,
        );
      }
    });
    testWidgets('''Watched further somewhere else, that place stays''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Watched further somewhere else, that place stays''');
        await bddSetUp(tester);
        await isOnThisDevice(tester, 'Test Movie');
        await iOpenTheApp(tester);
        await theServerGoesAway(tester);
        await iPlay(tester, 'Test Movie');
        await secondsPlay(tester, 600);
        await iLeaveThePlayer(tester);
        await isWatchedOnAnotherDevice(tester, 'Test Movie');
        await theServerIsBack(tester);
        await theServerHearsNothing(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Watched further somewhere else, that place stays''',
          success,
        );
      }
    });
    testWidgets('''Marked watched without a connection''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Marked watched without a connection''');
        await bddSetUp(tester);
        await isOnThisDevice(tester, 'Test Movie');
        await iOpenTheApp(tester);
        await theServerGoesAway(tester);
        await iGoToThePageOf(tester, 'Test Movie');
        await iMarkItWatched(tester);
        await itIsMarkedWatched(tester);
        await theServerIsBack(tester);
        await theServerHearsWasWatched(tester, 'Test Movie');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Marked watched without a connection''',
          success,
        );
      }
    });
    testWidgets('''The place the server had is there without it''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''The place the server had is there without it''');
        await bddSetUp(tester);
        await isOnThisDevice(tester, 'Test Movie');
        await theServerHasLeftAtSeconds(tester, 'Test Movie', 1200);
        await iOpenTheApp(tester);
        await theServerGoesAway(tester);
        await iGoToThePageOf(tester, 'Test Movie');
        await iSee(tester, 'Resume from 20:00');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The place the server had is there without it''',
          success,
        );
      }
    });
    testWidgets('''A library open when the connection goes gives way to home''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A library open when the connection goes gives way to home''');
        await bddSetUp(tester);
        await isOnThisDevice(tester, 'Test Movie');
        await iOpenTheApp(tester);
        await iGoToTheLibrary(tester, 'Movies');
        await theServerGoesAway(tester);
        await homeShowsOnly(tester, 'Test Movie');
        await iTapAmongMyMedia(tester, 'Movies');
        await iSee(tester, 'Test Movie');
        await theServerIsBack(tester);
        await homeShows(tester, 'HEVC Movie');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A library open when the connection goes gives way to home''',
          success,
        );
      }
    });
  });
}
