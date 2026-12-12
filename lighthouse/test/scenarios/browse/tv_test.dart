// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import './hook/hooks.dart';
import './step/the_app_is_signed_in.dart';
import './step/the_app_runs_on_a.dart';
import './step/i_open_the_page_of.dart';
import './step/i_press_on_the_remote.dart';
import './step/i_see_home.dart';
import './step/the_theme_is.dart';
import './step/there_are_more_libraries.dart';
import './step/i_go_home.dart';
import './step/i_put_the_focus_on_more.dart';
import './step/the_focus_is_on_the_first_library_under_more.dart';
import './step/the_first_library_under_more_is_open.dart';
import './step/i_pick_in_the_profile_menu.dart';
import './step/i_see_settings.dart';
import './step/i_do_not_see.dart';
import './step/the_focus_is_on.dart';
import './step/the_player_is_open.dart';
import './step/the_carousel_shows.dart';
import './step/i_wait_for_the_carousel_to_move_on.dart';
import './step/i_open_the_library.dart';
import './step/i_see_the_page_of.dart';
import './step/i_hold_on_the_remote.dart';
import './step/the_cards_actions_are_open.dart';
import './step/the_cards_actions_are_closed.dart';
import './step/i_open_the_search_for.dart';
import './step/the_focus_is_in_the_search_field.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''TV''', () {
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

    testWidgets('''The remote's Back leaves a page for the one before''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''The remote's Back leaves a page for the one before''');
        await bddSetUp(tester);
        await iOpenThePageOf(tester, 'Test Movie');
        await iPressOnTheRemote(tester, 'Back');
        await iSeeHome(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The remote's Back leaves a page for the one before''',
          success,
        );
      }
    });
    testWidgets(
        '''In Prime, the remote goes into More and opens a library from it''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''In Prime, the remote goes into More and opens a library from it''');
        await bddSetUp(tester);
        await theThemeIs(tester, 'Prime');
        await thereAreMoreLibraries(tester, 12);
        await iGoHome(tester);
        await iPutTheFocusOnMore(tester);
        await iPressOnTheRemote(tester, 'Center');
        await theFocusIsOnTheFirstLibraryUnderMore(tester);
        await iPressOnTheRemote(tester, 'Center');
        await theFirstLibraryUnderMoreIsOpen(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''In Prime, the remote goes into More and opens a library from it''',
          success,
        );
      }
    });
    testWidgets('''Settings offer no swipes, which are for touch''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''Settings offer no swipes, which are for touch''');
        await bddSetUp(tester);
        await iGoHome(tester);
        await iPickInTheProfileMenu(tester, 'Settings');
        await iSeeSettings(tester);
        await iDoNotSee(tester, 'Swipe for brightness and volume');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Settings offer no swipes, which are for touch''',
          success,
        );
      }
    });
    testWidgets(
        '''Home opens on the carousel's Play, which the center presses''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Home opens on the carousel's Play, which the center presses''');
        await bddSetUp(tester);
        await iGoHome(tester);
        await theFocusIsOn(tester, 'Play');
        await iPressOnTheRemote(tester, 'Center');
        await thePlayerIsOpen(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Home opens on the carousel's Play, which the center presses''',
          success,
        );
      }
    });
    testWidgets(
        '''Left and right at the carousel's ends turn it; the focus stays''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Left and right at the carousel's ends turn it; the focus stays''');
        await bddSetUp(tester);
        await iGoHome(tester);
        await iPressOnTheRemote(tester, 'Right');
        await theFocusIsOn(tester, 'More info');
        await iPressOnTheRemote(tester, 'Right');
        await theCarouselShows(tester, 'HEVC Movie');
        await theFocusIsOn(tester, 'More info');
        await iPressOnTheRemote(tester, 'Left');
        await iPressOnTheRemote(tester, 'Left');
        await theCarouselShows(tester, 'Test Movie');
        await theFocusIsOn(tester, 'Play');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Left and right at the carousel's ends turn it; the focus stays''',
          success,
        );
      }
    });
    testWidgets('''The carousel holds still while the focus is on it''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''The carousel holds still while the focus is on it''');
        await bddSetUp(tester);
        await iGoHome(tester);
        await iWaitForTheCarouselToMoveOn(tester);
        await theCarouselShows(tester, 'Test Movie');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The carousel holds still while the focus is on it''',
          success,
        );
      }
    });
    testWidgets(
        '''Down to a row, along it and no further, and back the same way''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Down to a row, along it and no further, and back the same way''');
        await bddSetUp(tester);
        await iGoHome(tester);
        await iPressOnTheRemote(tester, 'Down');
        await theFocusIsOn(tester, 'Test Movie');
        await iPressOnTheRemote(tester, 'Right');
        await theFocusIsOn(tester, 'HEVC Movie');
        await iPressOnTheRemote(tester, 'Right');
        await theFocusIsOn(tester, 'HEVC Movie');
        await iPressOnTheRemote(tester, 'Down');
        await theFocusIsOn(tester, 'Test Show');
        await iPressOnTheRemote(tester, 'Up');
        await theFocusIsOn(tester, 'HEVC Movie');
        await iPressOnTheRemote(tester, 'Left');
        await iPressOnTheRemote(tester, 'Up');
        await theFocusIsOn(tester, 'Play');
        await iPressOnTheRemote(tester, 'Up');
        await theFocusIsOn(tester, 'Home');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Down to a row, along it and no further, and back the same way''',
          success,
        );
      }
    });
    testWidgets(
        '''A library opens on its first card; the center opens it on Play''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A library opens on its first card; the center opens it on Play''');
        await bddSetUp(tester);
        await iOpenTheLibrary(tester, 'Movies');
        await theFocusIsOn(tester, 'Test Movie');
        await iPressOnTheRemote(tester, 'Center');
        await iSeeThePageOf(tester, 'Test Movie');
        await theFocusIsOn(tester, 'Play');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A library opens on its first card; the center opens it on Play''',
          success,
        );
      }
    });
    testWidgets('''A season's page opens on its Play''', (tester) async {
      var success = true;
      try {
        await beforeEach('''A season's page opens on its Play''');
        await bddSetUp(tester);
        await iOpenThePageOf(tester, 'Season 1');
        await theFocusIsOn(tester, 'Play S1:E1');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A season's page opens on its Play''',
          success,
        );
      }
    });
    testWidgets(
        '''Holding the center on a card opens its actions; Back returns''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Holding the center on a card opens its actions; Back returns''');
        await bddSetUp(tester);
        await iOpenTheLibrary(tester, 'Movies');
        await iHoldOnTheRemote(tester, 'Center');
        await theCardsActionsAreOpen(tester);
        await theFocusIsOn(tester, 'Play');
        await iPressOnTheRemote(tester, 'Back');
        await theCardsActionsAreClosed(tester);
        await theFocusIsOn(tester, 'Test Movie');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Holding the center on a card opens its actions; Back returns''',
          success,
        );
      }
    });
    testWidgets('''The menu key opens a card's actions too''', (tester) async {
      var success = true;
      try {
        await beforeEach('''The menu key opens a card's actions too''');
        await bddSetUp(tester);
        await iOpenTheLibrary(tester, 'Movies');
        await iPressOnTheRemote(tester, 'Menu');
        await theCardsActionsAreOpen(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The menu key opens a card's actions too''',
          success,
        );
      }
    });
    testWidgets('''Down from the search field to the results, and back up''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Down from the search field to the results, and back up''');
        await bddSetUp(tester);
        await iOpenTheSearchFor(tester, 'test');
        await theFocusIsInTheSearchField(tester);
        await iPressOnTheRemote(tester, 'Down');
        await theFocusIsOn(tester, 'Test Movie');
        await iPressOnTheRemote(tester, 'Up');
        await theFocusIsInTheSearchField(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Down from the search field to the results, and back up''',
          success,
        );
      }
    });
  });
}
