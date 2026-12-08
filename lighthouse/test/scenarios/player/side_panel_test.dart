// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import './hook/hooks.dart';
import './step/the_app_is_signed_in.dart';
import './step/has_been_watched.dart';
import './step/i_play.dart';
import './step/i_tap_the_button.dart';
import './step/the_panel_lists.dart';
import './step/is_in_the_panels_slot.dart';
import './step/the_panel_marks_as_playing.dart';
import './step/the_panel_marks_as_watched.dart';
import './step/was_stopped_at_seconds.dart';
import './step/i_see.dart';
import './step/i_press.dart';
import './step/the_stream_of_is_open.dart';
import './step/it_started_at_seconds.dart';
import './step/i_pick_in_the_panel.dart';
import './step/the_server_is_told_stopped_at_seconds.dart';
import './step/i_turn_the_wheel_over_the_episodes.dart';
import './step/the_volume_is.dart';
import './step/the_series_has_seasons.dart';
import './step/i_drag_the_episodes_up_by_rows.dart';
import './step/i_drag_the_episodes_down_by_rows.dart';
import './step/the_app_runs_on_a.dart';
import './step/there_is_no_button.dart';
import './step/has_a_chapter_from_minute.dart';
import './step/it_is_at_seconds.dart';
import './step/seconds_have_played.dart';
import './step/the_side_panel_is_open.dart';
import './step/the_side_panel_is_closed.dart';
import './step/the_player_is_still_open.dart';
import './step/it_is_paused.dart';
import './step/i_use_the_phones_back.dart';
import './step/the_player_is_closed.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''The player's side panel''', () {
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

    testWidgets(
        '''An episode's panel is a wheel with the one playing in its slot''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''An episode's panel is a wheel with the one playing in its slot''');
        await bddSetUp(tester);
        await hasBeenWatched(tester, 'episode-1');
        await iPlay(tester, 'episode-2');
        await iTapTheButton(tester, 'episodes');
        await thePanelLists(tester, '1. Episode 1, 2. Episode 2, 3. Episode 3');
        await isInThePanelsSlot(tester, '2. Episode 2');
        await thePanelMarksAsPlaying(tester, '2. Episode 2');
        await thePanelMarksAsWatched(tester, 'episode-1');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''An episode's panel is a wheel with the one playing in its slot''',
          success,
        );
      }
    });
    testWidgets(
        '''The episode in the slot tells more, and plays on from where it was left''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''The episode in the slot tells more, and plays on from where it was left''');
        await bddSetUp(tester);
        await wasStoppedAtSeconds(tester, 'episode-3', 600);
        await iPlay(tester, 'episode-1');
        await iTapTheButton(tester, 'episodes');
        await iSee(tester, 'Back to the video');
        await iPress(tester, 'Down');
        await isInThePanelsSlot(tester, '2. Episode 2');
        await iSee(tester, 'Play');
        await iPress(tester, 'Down');
        await isInThePanelsSlot(tester, '3. Episode 3');
        await iSee(tester, '35m left');
        await iSee(tester, 'Resume');
        await iPress(tester, 'Enter');
        await theStreamOfIsOpen(tester, 'episode-3');
        await itStartedAtSeconds(tester, 600);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The episode in the slot tells more, and plays on from where it was left''',
          success,
        );
      }
    });
    testWidgets(
        '''A tap rolls an episode into the slot, a second tap plays it''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A tap rolls an episode into the slot, a second tap plays it''');
        await bddSetUp(tester);
        await iPlay(tester, 'episode-2');
        await iTapTheButton(tester, 'episodes');
        await iPickInThePanel(tester, '3. Episode 3');
        await isInThePanelsSlot(tester, '3. Episode 3');
        await theStreamOfIsOpen(tester, 'episode-2');
        await iPickInThePanel(tester, '3. Episode 3');
        await theStreamOfIsOpen(tester, 'episode-3');
        await theServerIsToldStoppedAtSeconds(tester, 'episode-2', 0);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A tap rolls an episode into the slot, a second tap plays it''',
          success,
        );
      }
    });
    testWidgets('''One turn of the mouse wheel rolls one episode''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''One turn of the mouse wheel rolls one episode''');
        await bddSetUp(tester);
        await iPlay(tester, 'episode-1');
        await iTapTheButton(tester, 'episodes');
        await iTurnTheWheelOverTheEpisodes(tester, 'down');
        await isInThePanelsSlot(tester, '2. Episode 2');
        await iTurnTheWheelOverTheEpisodes(tester, 'down');
        await isInThePanelsSlot(tester, '3. Episode 3');
        await iTurnTheWheelOverTheEpisodes(tester, 'up');
        await isInThePanelsSlot(tester, '2. Episode 2');
        await theVolumeIs(tester, 100);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''One turn of the mouse wheel rolls one episode''',
          success,
        );
      }
    });
    testWidgets('''A drag always comes to rest on a whole episode''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''A drag always comes to rest on a whole episode''');
        await bddSetUp(tester);
        await theSeriesHasSeasons(tester, 3);
        await iPlay(tester, 'episode-1');
        await iTapTheButton(tester, 'episodes');
        await iDragTheEpisodesUpByRows(tester, 1.6);
        await isInThePanelsSlot(tester, '3. Episode 3');
        await iDragTheEpisodesDownByRows(tester, 0.3);
        await isInThePanelsSlot(tester, '2. Episode 2');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A drag always comes to rest on a whole episode''',
          success,
        );
      }
    });
    testWidgets('''On a phone a finger rolls it, and it has no arrows''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''On a phone a finger rolls it, and it has no arrows''');
        await bddSetUp(tester);
        await theAppRunsOnA(tester, 'phone');
        await theSeriesHasSeasons(tester, 3);
        await iPlay(tester, 'episode-1');
        await iTapTheButton(tester, 'episodes');
        await thereIsNoButton(tester, 'next episode in the panel');
        await iDragTheEpisodesUpByRows(tester, 1);
        await isInThePanelsSlot(tester, '2. Episode 2');
        await iPickInThePanel(tester, '2. Episode 2');
        await theStreamOfIsOpen(tester, 'episode-2');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''On a phone a finger rolls it, and it has no arrows''',
          success,
        );
      }
    });
    testWidgets('''The keys roll it and Enter plays the one in the slot''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''The keys roll it and Enter plays the one in the slot''');
        await bddSetUp(tester);
        await iPlay(tester, 'episode-1');
        await iTapTheButton(tester, 'episodes');
        await iPress(tester, 'Down');
        await iPress(tester, 'Down');
        await isInThePanelsSlot(tester, '3. Episode 3');
        await iPress(tester, 'Up');
        await iPress(tester, 'Enter');
        await theStreamOfIsOpen(tester, 'episode-2');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The keys roll it and Enter plays the one in the slot''',
          success,
        );
      }
    });
    testWidgets(
        '''The wheel runs on through the seasons, and jumps between them''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''The wheel runs on through the seasons, and jumps between them''');
        await bddSetUp(tester);
        await theSeriesHasSeasons(tester, 12);
        await iPlay(tester, 'episode-3');
        await iTapTheButton(tester, 'episodes');
        await iPress(tester, 'Down');
        await isInThePanelsSlot(tester, '1. Episode of season 2');
        await iSee(tester, 'Season 2');
        await iTapTheButton(tester, 'next season');
        await isInThePanelsSlot(tester, '1. Episode of season 3');
        await iTapTheButton(tester, 'previous season');
        await iTapTheButton(tester, 'previous season');
        await isInThePanelsSlot(tester, '1. Episode 1');
        await iSee(tester, 'Season 1');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The wheel runs on through the seasons, and jumps between them''',
          success,
        );
      }
    });
    testWidgets('''The playing one's season opens with it in the slot''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''The playing one's season opens with it in the slot''');
        await bddSetUp(tester);
        await theSeriesHasSeasons(tester, 12);
        await iPlay(tester, 'episode-s12');
        await iTapTheButton(tester, 'episodes');
        await isInThePanelsSlot(tester, '1. Episode of season 12');
        await iSee(tester, 'Season 12');
        await iSee(tester, 'Episode 1 of 1');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The playing one's season opens with it in the slot''',
          success,
        );
      }
    });
    testWidgets(
        '''A movie's chapters are a wheel, and a tap on the slot's goes there''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A movie's chapters are a wheel, and a tap on the slot's goes there''');
        await bddSetUp(tester);
        await hasAChapterFromMinute(tester, 'movie-1', 'Storm', 5);
        await iPlay(tester, 'movie-1');
        await iTapTheButton(tester, 'chapters');
        await thePanelLists(tester, 'Opening, Storm');
        await isInThePanelsSlot(tester, 'Opening');
        await thePanelMarksAsPlaying(tester, 'Opening');
        await iSee(tester, 'Chapter 1 of 2');
        await iPickInThePanel(tester, 'Storm');
        await isInThePanelsSlot(tester, 'Storm');
        await itIsAtSeconds(tester, 0);
        await iPickInThePanel(tester, 'Storm');
        await itIsAtSeconds(tester, 300);
        await thePanelMarksAsPlaying(tester, 'Storm');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A movie's chapters are a wheel, and a tap on the slot's goes there''',
          success,
        );
      }
    });
    testWidgets('''The chapters' wheel stays put while the movie plays on''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''The chapters' wheel stays put while the movie plays on''');
        await bddSetUp(tester);
        await hasAChapterFromMinute(tester, 'movie-1', 'Storm', 5);
        await iPlay(tester, 'movie-1');
        await iTapTheButton(tester, 'chapters');
        await secondsHavePlayed(tester, 300);
        await isInThePanelsSlot(tester, 'Opening');
        await thePanelMarksAsPlaying(tester, 'Storm');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The chapters' wheel stays put while the movie plays on''',
          success,
        );
      }
    });
    testWidgets('''The keys roll the chapters and Enter goes to the slot's''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''The keys roll the chapters and Enter goes to the slot's''');
        await bddSetUp(tester);
        await hasAChapterFromMinute(tester, 'movie-1', 'Storm', 5);
        await iPlay(tester, 'movie-1');
        await iTapTheButton(tester, 'chapters');
        await iPress(tester, 'Down');
        await isInThePanelsSlot(tester, 'Storm');
        await iPress(tester, 'Enter');
        await itIsAtSeconds(tester, 300);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The keys roll the chapters and Enter goes to the slot's''',
          success,
        );
      }
    });
    testWidgets('''A movie without chapters has no panel''', (tester) async {
      var success = true;
      try {
        await beforeEach('''A movie without chapters has no panel''');
        await bddSetUp(tester);
        await iPlay(tester, 'movie-1');
        await thereIsNoButton(tester, 'chapters');
        await thereIsNoButton(tester, 'panel tab');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A movie without chapters has no panel''',
          success,
        );
      }
    });
    testWidgets('''The tab on the right edge opens it''', (tester) async {
      var success = true;
      try {
        await beforeEach('''The tab on the right edge opens it''');
        await bddSetUp(tester);
        await theAppRunsOnA(tester, 'phone');
        await iPlay(tester, 'episode-1');
        await iTapTheButton(tester, 'panel tab');
        await theSidePanelIsOpen(tester);
        await iTapTheButton(tester, 'close panel');
        await theSidePanelIsClosed(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The tab on the right edge opens it''',
          success,
        );
      }
    });
    testWidgets('''C opens it, Esc closes it and not the player''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''C opens it, Esc closes it and not the player''');
        await bddSetUp(tester);
        await iPlay(tester, 'episode-1');
        await iPress(tester, 'C');
        await theSidePanelIsOpen(tester);
        await iPress(tester, 'Esc');
        await theSidePanelIsClosed(tester);
        await thePlayerIsStillOpen(tester);
        await iPress(tester, 'Space');
        await itIsPaused(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''C opens it, Esc closes it and not the player''',
          success,
        );
      }
    });
    testWidgets('''On a phone, Back closes the panel, then the player''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''On a phone, Back closes the panel, then the player''');
        await bddSetUp(tester);
        await theAppRunsOnA(tester, 'phone');
        await iPlay(tester, 'episode-1');
        await iTapTheButton(tester, 'episodes');
        await iUseThePhonesBack(tester);
        await theSidePanelIsClosed(tester);
        await thePlayerIsStillOpen(tester);
        await iUseThePhonesBack(tester);
        await thePlayerIsClosed(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''On a phone, Back closes the panel, then the player''',
          success,
        );
      }
    });
  });
}
