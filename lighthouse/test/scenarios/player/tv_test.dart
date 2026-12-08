// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import './hook/hooks.dart';
import './step/the_app_is_signed_in.dart';
import './step/the_app_runs_on_a.dart';
import './step/i_play.dart';
import './step/i_press_on_the_remote.dart';
import './step/it_is_paused.dart';
import './step/it_is_playing.dart';
import './step/it_is_at_seconds.dart';
import './step/i_wait.dart';
import './step/seconds_have_played.dart';
import './step/i_am_back_on_the_page_of.dart';
import './step/the_server_is_told_stopped_at_seconds.dart';
import './step/the_controls_are_hidden.dart';
import './step/the_controls_are_shown.dart';
import './step/the_focus_is_on_the.dart';
import './step/the_volume_is.dart';
import './step/there_is_no_button.dart';
import './step/i_see_the_button.dart';
import './step/the_player_is_still_open.dart';
import './step/i_press_on_the_remote_until_the_focus_is_on_the.dart';
import './step/i_hold_on_the_remote_for_seconds.dart';
import './step/the_settings_panel_shows_its_list.dart';
import './step/the_focus_is_on.dart';
import './step/the_settings_panel_is_closed.dart';
import './step/the_server_is_told_the_subtitle.dart';
import './step/i_see_the_pause_screen.dart';
import './step/the_side_panel_is_open.dart';
import './step/is_in_the_panels_slot.dart';
import './step/the_side_panel_is_closed.dart';
import './step/the_stream_of_is_open.dart';
import './step/the_episode_reaches_its_last_seconds.dart';
import './step/the_player_is_closed.dart';
import './step/the_playback_breaks_off.dart';
import './step/it_started_at_seconds.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''Playing on a TV''', () {
    Future<void> bddSetUp(WidgetTester tester) async {
      await theAppIsSignedIn(tester);
      await theAppRunsOnA(tester, 'TV');
    }

    Future<void> beforeEach(String title, [List<String>? tags]) async {
      await Hooks.beforeEach(title, tags);
    }

    Future<void> afterEach(String title, bool success,
        [List<String>? tags]) async {
      await Hooks.afterEach(title, success, tags);
    }

    testWidgets('''Play/Pause pauses and plays''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Play/Pause pauses and plays''');
        await bddSetUp(tester);
        await iPlay(tester, 'movie-1');
        await iPressOnTheRemote(tester, 'Play/Pause');
        await itIsPaused(tester);
        await iPressOnTheRemote(tester, 'Play/Pause');
        await itIsPlaying(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Play/Pause pauses and plays''',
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
    testWidgets('''Back saves the place and leaves the player''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''Back saves the place and leaves the player''');
        await bddSetUp(tester);
        await iPlay(tester, 'movie-1');
        await iWait(tester, '4 seconds');
        await secondsHavePlayed(tester, 42);
        await iPressOnTheRemote(tester, 'Back');
        await iAmBackOnThePageOf(tester, 'Test Movie');
        await theServerIsToldStoppedAtSeconds(tester, 'movie-1', 42);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Back saves the place and leaves the player''',
          success,
        );
      }
    });
    testWidgets(
        '''With the controls hidden, left and right seek and the center shows them''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''With the controls hidden, left and right seek and the center shows them''');
        await bddSetUp(tester);
        await iPlay(tester, 'movie-1');
        await iWait(tester, '4 seconds');
        await theControlsAreHidden(tester);
        await iPressOnTheRemote(tester, 'Right');
        await iPressOnTheRemote(tester, 'Right');
        await itIsAtSeconds(tester, 20);
        await iPressOnTheRemote(tester, 'Left');
        await itIsAtSeconds(tester, 10);
        await iWait(tester, '4 seconds');
        await iPressOnTheRemote(tester, 'Center');
        await theControlsAreShown(tester);
        await theFocusIsOnThe(tester, 'play/pause');
        await itIsPlaying(tester);
        await iPressOnTheRemote(tester, 'Center');
        await itIsPaused(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''With the controls hidden, left and right seek and the center shows them''',
          success,
        );
      }
    });
    testWidgets(
        '''Down shows the controls; the arrows go between them, and the seek bar seeks''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Down shows the controls; the arrows go between them, and the seek bar seeks''');
        await bddSetUp(tester);
        await iPlay(tester, 'movie-1');
        await iWait(tester, '4 seconds');
        await iPressOnTheRemote(tester, 'Down');
        await theControlsAreShown(tester);
        await theFocusIsOnThe(tester, 'play/pause');
        await iPressOnTheRemote(tester, 'Down');
        await theFocusIsOnThe(tester, 'seek bar');
        await iPressOnTheRemote(tester, 'Right');
        await itIsAtSeconds(tester, 10);
        await iPressOnTheRemote(tester, 'Up');
        await theFocusIsOnThe(tester, 'play/pause');
        await iPressOnTheRemote(tester, 'Right');
        await theFocusIsOnThe(tester, 'previous');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Down shows the controls; the arrows go between them, and the seek bar seeks''',
          success,
        );
      }
    });
    testWidgets(
        '''Up and down are not the volume, and there is no volume to set''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Up and down are not the volume, and there is no volume to set''');
        await bddSetUp(tester);
        await iPlay(tester, 'movie-1');
        await iPressOnTheRemote(tester, 'Up');
        await iPressOnTheRemote(tester, 'Down');
        await theVolumeIs(tester, 100);
        await thereIsNoButton(tester, 'mute');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Up and down are not the volume, and there is no volume to set''',
          success,
        );
      }
    });
    testWidgets('''A TV is always full screen: no button for it''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''A TV is always full screen: no button for it''');
        await bddSetUp(tester);
        await iPlay(tester, 'movie-1');
        await iPressOnTheRemote(tester, 'Down');
        await iSeeTheButton(tester, 'play/pause');
        await thereIsNoButton(tester, 'full screen');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A TV is always full screen: no button for it''',
          success,
        );
      }
    });
    testWidgets('''Back hides the controls, then leaves''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Back hides the controls, then leaves''');
        await bddSetUp(tester);
        await iPlay(tester, 'movie-1');
        await iPressOnTheRemote(tester, 'Down');
        await iPressOnTheRemote(tester, 'Back');
        await theControlsAreHidden(tester);
        await thePlayerIsStillOpen(tester);
        await iPressOnTheRemote(tester, 'Back');
        await iAmBackOnThePageOf(tester, 'Test Movie');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Back hides the controls, then leaves''',
          success,
        );
      }
    });
    testWidgets('''Holding the center presses a control once''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''Holding the center presses a control once''');
        await bddSetUp(tester);
        await iPlay(tester, 'movie-1');
        await iPressOnTheRemote(tester, 'Down');
        await iPressOnTheRemoteUntilTheFocusIsOnThe(tester, 'Right', '+10 s');
        await iHoldOnTheRemoteForSeconds(tester, 'Center', 2);
        await itIsAtSeconds(tester, 10);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Holding the center presses a control once''',
          success,
        );
      }
    });
    testWidgets('''The settings with the arrows, and Back out of them''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''The settings with the arrows, and Back out of them''');
        await bddSetUp(tester);
        await iPlay(tester, 'movie-1');
        await iPressOnTheRemote(tester, 'Down');
        await iPressOnTheRemoteUntilTheFocusIsOnThe(
            tester, 'Right', 'settings');
        await iPressOnTheRemote(tester, 'Center');
        await theSettingsPanelShowsItsList(tester);
        await theFocusIsOn(tester, 'Audio');
        await iPressOnTheRemote(tester, 'Down');
        await theFocusIsOn(tester, 'Subtitles');
        await iPressOnTheRemote(tester, 'Center');
        await iPressOnTheRemote(tester, 'Back');
        await theFocusIsOn(tester, 'Subtitles');
        await iPressOnTheRemote(tester, 'Back');
        await theSettingsPanelIsClosed(tester);
        await theFocusIsOnThe(tester, 'settings');
        await theControlsAreShown(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The settings with the arrows, and Back out of them''',
          success,
        );
      }
    });
    testWidgets('''A subtitle picked with the arrows''', (tester) async {
      var success = true;
      try {
        await beforeEach('''A subtitle picked with the arrows''');
        await bddSetUp(tester);
        await iPlay(tester, 'movie-1');
        await iPressOnTheRemote(tester, 'Down');
        await iPressOnTheRemoteUntilTheFocusIsOnThe(
            tester, 'Right', 'settings');
        await iPressOnTheRemote(tester, 'Center');
        await iPressOnTheRemote(tester, 'Down');
        await iPressOnTheRemote(tester, 'Center');
        await theFocusIsOn(tester, 'Off');
        await iPressOnTheRemote(tester, 'Down');
        await iPressOnTheRemote(tester, 'Center');
        await theServerIsToldTheSubtitle(tester, 'Portuguese');
        await theSettingsPanelIsClosed(tester);
        await theFocusIsOnThe(tester, 'settings');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A subtitle picked with the arrows''',
          success,
        );
      }
    });
    testWidgets(
        '''The settings opened over the pause screen give the focus back''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''The settings opened over the pause screen give the focus back''');
        await bddSetUp(tester);
        await iPlay(tester, 'movie-1');
        await iPressOnTheRemote(tester, 'Play/Pause');
        await iWait(tester, '6 seconds');
        await iSeeThePauseScreen(tester);
        await iPressOnTheRemote(tester, 'Down');
        await iPressOnTheRemoteUntilTheFocusIsOnThe(
            tester, 'Right', 'settings');
        await iPressOnTheRemote(tester, 'Center');
        await iPressOnTheRemote(tester, 'Down');
        await iPressOnTheRemote(tester, 'Center');
        await iPressOnTheRemote(tester, 'Down');
        await iPressOnTheRemote(tester, 'Center');
        await theSettingsPanelIsClosed(tester);
        await theFocusIsOnThe(tester, 'settings');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The settings opened over the pause screen give the focus back''',
          success,
        );
      }
    });
    testWidgets(
        '''The episodes panel: up and down roll it, the center plays, Back closes it''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''The episodes panel: up and down roll it, the center plays, Back closes it''');
        await bddSetUp(tester);
        await iPlay(tester, 'episode-1');
        await iPressOnTheRemote(tester, 'Down');
        await iPressOnTheRemoteUntilTheFocusIsOnThe(
            tester, 'Right', 'episodes');
        await iPressOnTheRemote(tester, 'Center');
        await theSidePanelIsOpen(tester);
        await iPressOnTheRemote(tester, 'Down');
        await isInThePanelsSlot(tester, '2. Episode 2');
        await iPressOnTheRemote(tester, 'Back');
        await theSidePanelIsClosed(tester);
        await theFocusIsOnThe(tester, 'episodes');
        await iPressOnTheRemote(tester, 'Center');
        await iPressOnTheRemote(tester, 'Down');
        await iPressOnTheRemote(tester, 'Center');
        await theStreamOfIsOpen(tester, 'episode-2');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The episodes panel: up and down roll it, the center plays, Back closes it''',
          success,
        );
      }
    });
    testWidgets('''The pause screen's next episode, with the arrows''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''The pause screen's next episode, with the arrows''');
        await bddSetUp(tester);
        await iPlay(tester, 'episode-1');
        await iPressOnTheRemote(tester, 'Play/Pause');
        await iWait(tester, '6 seconds');
        await iSeeThePauseScreen(tester);
        await iPressOnTheRemote(tester, 'Down');
        await theFocusIsOnThe(tester, 'play/pause');
        await iPressOnTheRemote(tester, 'Up');
        await theFocusIsOn(tester, 'Episode 2');
        await iPressOnTheRemote(tester, 'Center');
        await theStreamOfIsOpen(tester, 'episode-2');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The pause screen's next episode, with the arrows''',
          success,
        );
      }
    });
    testWidgets('''The Up next card takes the focus: the center watches now''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''The Up next card takes the focus: the center watches now''');
        await bddSetUp(tester);
        await iPlay(tester, 'episode-1');
        await theEpisodeReachesItsLastSeconds(tester, 6);
        await theFocusIsOn(tester, 'Watch now');
        await iPressOnTheRemote(tester, 'Center');
        await theStreamOfIsOpen(tester, 'episode-2');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The Up next card takes the focus: the center watches now''',
          success,
        );
      }
    });
    testWidgets('''Back takes the focus off the Up next card, then leaves''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Back takes the focus off the Up next card, then leaves''');
        await bddSetUp(tester);
        await iPlay(tester, 'episode-1');
        await iWait(tester, '4 seconds');
        await theEpisodeReachesItsLastSeconds(tester, 6);
        await theFocusIsOn(tester, 'Watch now');
        await iPressOnTheRemote(tester, 'Back');
        await thePlayerIsStillOpen(tester);
        await iPressOnTheRemote(tester, 'Down');
        await theFocusIsOnThe(tester, 'play/pause');
        await iPressOnTheRemote(tester, 'Back');
        await iPressOnTheRemote(tester, 'Back');
        await thePlayerIsClosed(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Back takes the focus off the Up next card, then leaves''',
          success,
        );
      }
    });
    testWidgets('''Playback that breaks off: Resume has the focus''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''Playback that breaks off: Resume has the focus''');
        await bddSetUp(tester);
        await iPlay(tester, 'movie-1');
        await secondsHavePlayed(tester, 30);
        await thePlaybackBreaksOff(tester);
        await theFocusIsOnThe(tester, 'resume after break');
        await iPressOnTheRemote(tester, 'Center');
        await itStartedAtSeconds(tester, 30);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Playback that breaks off: Resume has the focus''',
          success,
        );
      }
    });
    testWidgets(
        '''Locked, any key shows the padlock, and the center held unlocks''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Locked, any key shows the padlock, and the center held unlocks''');
        await bddSetUp(tester);
        await iPlay(tester, 'movie-1');
        await iPressOnTheRemote(tester, 'Down');
        await iPressOnTheRemoteUntilTheFocusIsOnThe(tester, 'Right', 'lock');
        await iPressOnTheRemote(tester, 'Center');
        await theControlsAreHidden(tester);
        await theFocusIsOn(tester, 'Hold to unlock');
        await iWait(tester, '4 seconds');
        await thereIsNoButton(tester, 'unlock');
        await iPressOnTheRemote(tester, 'Back');
        await thePlayerIsStillOpen(tester);
        await iSeeTheButton(tester, 'unlock');
        await iWait(tester, '4 seconds');
        await iHoldOnTheRemoteForSeconds(tester, 'Center', 2);
        await theControlsAreShown(tester);
        await thereIsNoButton(tester, 'unlock');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Locked, any key shows the padlock, and the center held unlocks''',
          success,
        );
      }
    });
  });
}
