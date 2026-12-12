// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import './hook/hooks.dart';
import './step/the_app_is_signed_in.dart';
import './step/the_app_runs_on_a.dart';
import './step/i_play.dart';
import './step/i_press_on_the_remote.dart';
import './step/it_is_playing.dart';
import './step/it_is_paused.dart';
import './step/it_is_at_seconds.dart';
import './step/seconds_have_played.dart';
import './step/i_am_back_on_the_page_of.dart';
import './step/the_server_is_told_stopped_at_seconds.dart';
import './step/the_controls_are_hidden.dart';
import './step/the_player_is_still_open.dart';
import './step/i_press_on_the_remote_until_the_focus_is_on_the.dart';
import './step/the_settings_panel_shows_its_list.dart';
import './step/the_settings_panel_is_closed.dart';
import './step/the_focus_is_on_the.dart';
import './step/the_controls_are_shown.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''Playing on a Samsung TV''', () {
    Future<void> bddSetUp(WidgetTester tester) async {
      await theAppIsSignedIn(tester);
      await theAppRunsOnA(tester, 'Samsung TV');
    }

    Future<void> beforeEach(String title, [List<String>? tags]) async {
      await Hooks.beforeEach(title, tags);
    }

    Future<void> afterEach(String title, bool success,
        [List<String>? tags]) async {
      await Hooks.afterEach(title, success, tags);
    }

    testWidgets('''Play plays and Pause pauses, neither the other way''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Play plays and Pause pauses, neither the other way''');
        await bddSetUp(tester);
        await iPlay(tester, 'movie-1');
        await iPressOnTheRemote(tester, 'Play');
        await itIsPlaying(tester);
        await iPressOnTheRemote(tester, 'Pause');
        await itIsPaused(tester);
        await iPressOnTheRemote(tester, 'Pause');
        await itIsPaused(tester);
        await iPressOnTheRemote(tester, 'Play');
        await itIsPlaying(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Play plays and Pause pauses, neither the other way''',
          success,
        );
      }
    });
    testWidgets('''Fast forward and rewind seek a minute''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Fast forward and rewind seek a minute''');
        await bddSetUp(tester);
        await iPlay(tester, 'movie-1');
        await iPressOnTheRemote(tester, 'Fast forward');
        await itIsAtSeconds(tester, 60);
        await iPressOnTheRemote(tester, 'Rewind');
        await itIsAtSeconds(tester, 0);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Fast forward and rewind seek a minute''',
          success,
        );
      }
    });
    testWidgets('''Stop saves the place and leaves the player''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''Stop saves the place and leaves the player''');
        await bddSetUp(tester);
        await iPlay(tester, 'movie-1');
        await secondsHavePlayed(tester, 42);
        await iPressOnTheRemote(tester, 'Stop');
        await iAmBackOnThePageOf(tester, 'Test Movie');
        await theServerIsToldStoppedAtSeconds(tester, 'movie-1', 42);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Stop saves the place and leaves the player''',
          success,
        );
      }
    });
    testWidgets('''Back hides the controls, then saves the place and leaves''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Back hides the controls, then saves the place and leaves''');
        await bddSetUp(tester);
        await iPlay(tester, 'movie-1');
        await secondsHavePlayed(tester, 42);
        await iPressOnTheRemote(tester, 'Down');
        await iPressOnTheRemote(tester, 'Back');
        await theControlsAreHidden(tester);
        await thePlayerIsStillOpen(tester);
        await iPressOnTheRemote(tester, 'Back');
        await iAmBackOnThePageOf(tester, 'Test Movie');
        await theServerIsToldStoppedAtSeconds(tester, 'movie-1', 42);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Back hides the controls, then saves the place and leaves''',
          success,
        );
      }
    });
    testWidgets('''Back closes the settings first''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Back closes the settings first''');
        await bddSetUp(tester);
        await iPlay(tester, 'movie-1');
        await iPressOnTheRemote(tester, 'Down');
        await iPressOnTheRemoteUntilTheFocusIsOnThe(
            tester, 'Right', 'settings');
        await iPressOnTheRemote(tester, 'Center');
        await theSettingsPanelShowsItsList(tester);
        await iPressOnTheRemote(tester, 'Back');
        await theSettingsPanelIsClosed(tester);
        await theFocusIsOnThe(tester, 'settings');
        await theControlsAreShown(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Back closes the settings first''',
          success,
        );
      }
    });
  });
}
