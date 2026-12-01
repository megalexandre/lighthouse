// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import './hook/hooks.dart';
import './step/the_app_is_signed_in.dart';
import './step/i_play.dart';
import './step/i_press.dart';
import './step/there_is_no_pause_screen.dart';
import './step/i_wait.dart';
import './step/i_see_the_pause_screen.dart';
import './step/i_see.dart';
import './step/the_controls_are_hidden.dart';
import './step/it_is_playing.dart';
import './step/the_pause_screen_offers.dart';
import './step/i_pick_on_the_pause_screen.dart';
import './step/is_playing.dart';
import './step/the_series_has_a_second_season_with.dart';
import './step/has_a_chapter_from_minute.dart';
import './step/it_is_at_seconds.dart';
import './step/seconds_have_played.dart';
import './step/i_move_the_mouse_over_the_video.dart';
import './step/the_controls_are_shown.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''The pause screen''', () {
    Future<void> bddSetUp(WidgetTester tester) async {
      await theAppIsSignedIn(tester);
    }

    Future<void> beforeEach(String title, [List<String>? tags]) async {
      await Hooks.beforeEach(title, tags);
    }

    Future<void> afterEach(
      String title,
      bool success, [
      List<String>? tags,
    ]) async {
      await Hooks.afterEach(title, success, tags);
    }

    testWidgets(
      '''Paused a while, the pause screen shows, and playing takes it away''',
      (tester) async {
        var success = true;
        try {
          await beforeEach(
            '''Paused a while, the pause screen shows, and playing takes it away''',
          );
          await bddSetUp(tester);
          await iPlay(tester, 'episode-1');
          await iPress(tester, 'Space');
          await thereIsNoPauseScreen(tester);
          await iWait(tester, '6 seconds');
          await iSeeThePauseScreen(tester);
          await iSee(tester, 'Test Show');
          await iSee(tester, 'Episode 1');
          await theControlsAreHidden(tester);
          await iPress(tester, 'Space');
          await thereIsNoPauseScreen(tester);
          await itIsPlaying(tester);
        } catch (_) {
          success = false;
          rethrow;
        } finally {
          await afterEach(
            '''Paused a while, the pause screen shows, and playing takes it away''',
            success,
          );
        }
      },
    );
    testWidgets('''It offers the episodes after this one''', (tester) async {
      var success = true;
      try {
        await beforeEach('''It offers the episodes after this one''');
        await bddSetUp(tester);
        await iPlay(tester, 'episode-1');
        await iPress(tester, 'Space');
        await iWait(tester, '6 seconds');
        await thePauseScreenOffers(tester, 'Episode 2, Episode 3');
        await iPickOnThePauseScreen(tester, 'Episode 3');
        await isPlaying(tester, 'episode-3');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach('''It offers the episodes after this one''', success);
      }
    });
    testWidgets('''The last episode of a season offers the next season's''', (
      tester,
    ) async {
      var success = true;
      try {
        await beforeEach(
          '''The last episode of a season offers the next season's''',
        );
        await bddSetUp(tester);
        await theSeriesHasASecondSeasonWith(tester, 'Episode 4');
        await iPlay(tester, 'episode-3');
        await iPress(tester, 'Space');
        await iWait(tester, '6 seconds');
        await thePauseScreenOffers(tester, 'Episode 4');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The last episode of a season offers the next season's''',
          success,
        );
      }
    });
    testWidgets('''A movie with chapter marks offers its next chapters''', (
      tester,
    ) async {
      var success = true;
      try {
        await beforeEach(
          '''A movie with chapter marks offers its next chapters''',
        );
        await bddSetUp(tester);
        await hasAChapterFromMinute(tester, 'movie-1', 'Storm', 5);
        await iPlay(tester, 'movie-1');
        await iPress(tester, 'Space');
        await iWait(tester, '6 seconds');
        await thePauseScreenOffers(tester, 'Storm');
        await iPickOnThePauseScreen(tester, 'Storm');
        await itIsAtSeconds(tester, 300);
        await itIsPlaying(tester);
        await thereIsNoPauseScreen(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A movie with chapter marks offers its next chapters''',
          success,
        );
      }
    });
    testWidgets('''Past its last chapter, a movie offers none''', (
      tester,
    ) async {
      var success = true;
      try {
        await beforeEach('''Past its last chapter, a movie offers none''');
        await bddSetUp(tester);
        await hasAChapterFromMinute(tester, 'movie-1', 'Storm', 5);
        await iPlay(tester, 'movie-1');
        await secondsHavePlayed(tester, 360);
        await iPress(tester, 'Space');
        await iWait(tester, '6 seconds');
        await iSeeThePauseScreen(tester);
        await thePauseScreenOffers(tester, '');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Past its last chapter, a movie offers none''',
          success,
        );
      }
    });
    testWidgets(
      '''A movie without chapter marks offers nothing, only its overview''',
      (tester) async {
        var success = true;
        try {
          await beforeEach(
            '''A movie without chapter marks offers nothing, only its overview''',
          );
          await bddSetUp(tester);
          await iPlay(tester, 'movie-1');
          await iPress(tester, 'Space');
          await iWait(tester, '6 seconds');
          await iSeeThePauseScreen(tester);
          await iSee(tester, 'A movie made for tests.');
          await thePauseScreenOffers(tester, '');
        } catch (_) {
          success = false;
          rethrow;
        } finally {
          await afterEach(
            '''A movie without chapter marks offers nothing, only its overview''',
            success,
          );
        }
      },
    );
    testWidgets('''The mouse brings the controls back over it''', (
      tester,
    ) async {
      var success = true;
      try {
        await beforeEach('''The mouse brings the controls back over it''');
        await bddSetUp(tester);
        await iPlay(tester, 'episode-1');
        await iPress(tester, 'Space');
        await iWait(tester, '6 seconds');
        await iMoveTheMouseOverTheVideo(tester);
        await theControlsAreShown(tester);
        await iSeeThePauseScreen(tester);
        await iWait(tester, '4 seconds');
        await theControlsAreHidden(tester);
        await iSeeThePauseScreen(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The mouse brings the controls back over it''',
          success,
        );
      }
    });
  });
}
