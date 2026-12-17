// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import './hook/hooks.dart';
import './step/the_app_is_signed_in.dart';
import './step/i_go_home.dart';
import './step/i_see_in_the_row.dart';
import './step/there_is_no_row.dart';
import './step/is_percent_watched.dart';
import './step/is_next_up.dart';
import './step/the_row_shows_how_much_is_watched.dart';
import './step/is_being_watched.dart';
import './step/is_watched_again_up_to_seconds.dart';
import './step/the_row_shows_no_check.dart';
import './step/i_tap_in_the_row.dart';
import './step/is_playing_from_seconds.dart';
import './step/was_left_at_seconds.dart';
import './step/i_rightclick_in_the_row.dart';
import './step/i_tap_in_the_cards_actions.dart';
import './step/the_server_is_told_to_forget_where_was_left.dart';
import './step/i_tap_undo.dart';
import './step/the_server_cannot_save_what_was_watched_or_read.dart';
import './step/i_see_a_message.dart';
import './step/the_cards_actions_offer_no_removing.dart';
import './step/was_left_on_page.dart';
import './step/the_reader_is_open.dart';
import './step/was_read_to_the_end.dart';
import './step/is_left_out_of_latest_on_the_server.dart';
import './step/i_see_the_page_of.dart';
import './step/there_is_something_in_every_row.dart';
import './step/the_row_cannot_be_loaded.dart';
import './step/the_row_says.dart';
import './step/the_server_answers_again.dart';
import './step/i_tap_retry_in_the_row.dart';
import './step/the_theme_is.dart';
import './step/the_list_of_libraries_cannot_be_loaded.dart';
import './step/i_see.dart';
import './step/i_tap_retry.dart';
import './step/i_see_the_libraries.dart';
import './step/there_are_no_libraries.dart';
import './step/i_pull_home_down.dart';
import './step/i_open.dart';
import './step/i_see_the_library.dart';
import './step/i_go_back.dart';
import './step/i_see_home.dart';
import './step/there_is_no_bar_of_tabs.dart';
import './step/there_is_no_carousel.dart';
import './step/no_row_has_arrows.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''Home''', () {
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

    testWidgets('''The libraries, then the latest of each''', (tester) async {
      var success = true;
      try {
        await beforeEach('''The libraries, then the latest of each''');
        await bddSetUp(tester);
        await iGoHome(tester);
        await iSeeInTheRow(tester, 'Movies', 'My media');
        await iSeeInTheRow(tester, 'Shows', 'My media');
        await iSeeInTheRow(tester, 'Music', 'My media');
        await iSeeInTheRow(tester, 'Test Movie', 'Latest in Movies');
        await iSeeInTheRow(tester, 'Test Show', 'Latest in Shows');
        await iSeeInTheRow(tester, 'Test Album', 'Latest in Music');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The libraries, then the latest of each''',
          success,
        );
      }
    });
    testWidgets('''Rows with nothing in them are left out''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Rows with nothing in them are left out''');
        await bddSetUp(tester);
        await iGoHome(tester);
        await thereIsNoRow(tester, 'Continue watching');
        await thereIsNoRow(tester, 'Next up');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Rows with nothing in them are left out''',
          success,
        );
      }
    });
    testWidgets('''What is being watched, and what comes next''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''What is being watched, and what comes next''');
        await bddSetUp(tester);
        await isPercentWatched(tester, 'Test Movie', 40);
        await isNextUp(tester, 'Episode 2');
        await iGoHome(tester);
        await iSeeInTheRow(tester, 'Test Movie', 'Continue watching');
        await theRowShowsHowMuchIsWatched(tester, 'Continue watching');
        await iSeeInTheRow(tester, 'Test Show · S1:E2', 'Next up');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''What is being watched, and what comes next''',
          success,
        );
      }
    });
    testWidgets('''Next up leaves out what Continue watching has''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''Next up leaves out what Continue watching has''');
        await bddSetUp(tester);
        await isNextUp(tester, 'Episode 2');
        await isBeingWatched(tester, 'Episode 2');
        await iGoHome(tester);
        await iSeeInTheRow(tester, 'Test Show · S1:E2', 'Continue watching');
        await thereIsNoRow(tester, 'Next up');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Next up leaves out what Continue watching has''',
          success,
        );
      }
    });
    testWidgets(
        '''A video watched again shows how far, not the check, and plays on from there''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A video watched again shows how far, not the check, and plays on from there''');
        await bddSetUp(tester);
        await isWatchedAgainUpToSeconds(tester, 'Test Movie', 30);
        await iGoHome(tester);
        await theRowShowsHowMuchIsWatched(tester, 'Continue watching');
        await theRowShowsNoCheck(tester, 'Continue watching');
        await iTapInTheRow(tester, 'Test Movie', 'Continue watching');
        await isPlayingFromSeconds(tester, 'Test Movie', 30);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A video watched again shows how far, not the check, and plays on from there''',
          success,
        );
      }
    });
    testWidgets('''A video in Continue watching says how much is left''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A video in Continue watching says how much is left''');
        await bddSetUp(tester);
        await wasLeftAtSeconds(tester, 'Test Movie', 30);
        await iGoHome(tester);
        await iSeeInTheRow(tester, '1h 31m left', 'Continue watching');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A video in Continue watching says how much is left''',
          success,
        );
      }
    });
    testWidgets(
        '''A right click takes a video off Continue watching, and Undo puts it back''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A right click takes a video off Continue watching, and Undo puts it back''');
        await bddSetUp(tester);
        await wasLeftAtSeconds(tester, 'Test Movie', 30);
        await iGoHome(tester);
        await iRightclickInTheRow(tester, 'Test Movie', 'Continue watching');
        await iTapInTheCardsActions(tester, 'remove');
        await theServerIsToldToForgetWhereWasLeft(tester, 'Test Movie');
        await thereIsNoRow(tester, 'Continue watching');
        await iTapUndo(tester);
        await iSeeInTheRow(tester, 'Test Movie', 'Continue watching');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A right click takes a video off Continue watching, and Undo puts it back''',
          success,
        );
      }
    });
    testWidgets(
        '''Taking a video off Continue watching when the server cannot save it says so''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Taking a video off Continue watching when the server cannot save it says so''');
        await bddSetUp(tester);
        await wasLeftAtSeconds(tester, 'Test Movie', 30);
        await theServerCannotSaveWhatWasWatchedOrRead(tester);
        await iGoHome(tester);
        await iRightclickInTheRow(tester, 'Test Movie', 'Continue watching');
        await iTapInTheCardsActions(tester, 'remove');
        await iSeeAMessage(tester,
            'Cannot reach http://jellyfin.test:8096. Check the address and that the server is running.');
        await iSeeInTheRow(tester, 'Test Movie', 'Continue watching');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Taking a video off Continue watching when the server cannot save it says so''',
          success,
        );
      }
    });
    testWidgets('''Only a card in Continue watching can be taken off it''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Only a card in Continue watching can be taken off it''');
        await bddSetUp(tester);
        await wasLeftAtSeconds(tester, 'Test Movie', 30);
        await iGoHome(tester);
        await iRightclickInTheRow(tester, 'Test Movie', 'Latest in Movies');
        await theCardsActionsOfferNoRemoving(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Only a card in Continue watching can be taken off it''',
          success,
        );
      }
    });
    testWidgets(
        '''A card in Continue watching plays on from where it was left''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A card in Continue watching plays on from where it was left''');
        await bddSetUp(tester);
        await wasLeftAtSeconds(tester, 'Test Movie', 30);
        await iGoHome(tester);
        await iTapInTheRow(tester, 'Test Movie', 'Continue watching');
        await isPlayingFromSeconds(tester, 'Test Movie', 30);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A card in Continue watching plays on from where it was left''',
          success,
        );
      }
    });
    testWidgets('''A card in Next up plays the episode''', (tester) async {
      var success = true;
      try {
        await beforeEach('''A card in Next up plays the episode''');
        await bddSetUp(tester);
        await isNextUp(tester, 'Episode 2');
        await iGoHome(tester);
        await iTapInTheRow(tester, 'Episode 2', 'Next up');
        await isPlayingFromSeconds(tester, 'Episode 2', 0);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A card in Next up plays the episode''',
          success,
        );
      }
    });
    testWidgets('''A book in Continue reading opens in the reader''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''A book in Continue reading opens in the reader''');
        await bddSetUp(tester);
        await wasLeftOnPage(tester, 'Test Comic', 3);
        await iGoHome(tester);
        await iTapInTheRow(tester, 'Test Comic', 'Continue reading');
        await theReaderIsOpen(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A book in Continue reading opens in the reader''',
          success,
        );
      }
    });
    testWidgets('''A book read to the end leaves Continue reading''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''A book read to the end leaves Continue reading''');
        await bddSetUp(tester);
        await wasReadToTheEnd(tester, 'Test Comic');
        await iGoHome(tester);
        await thereIsNoRow(tester, 'Continue reading');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A book read to the end leaves Continue reading''',
          success,
        );
      }
    });
    testWidgets(
        '''Libraries left out of Latest on the server have no Latest row''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Libraries left out of Latest on the server have no Latest row''');
        await bddSetUp(tester);
        await isLeftOutOfLatestOnTheServer(tester, 'Shows');
        await iGoHome(tester);
        await thereIsNoRow(tester, 'Latest in Shows');
        await iSeeInTheRow(tester, 'Test Movie', 'Latest in Movies');
        await iSeeInTheRow(tester, 'Shows', 'My media');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Libraries left out of Latest on the server have no Latest row''',
          success,
        );
      }
    });
    testWidgets('''A card in Latest opens its page''', (tester) async {
      var success = true;
      try {
        await beforeEach('''A card in Latest opens its page''');
        await bddSetUp(tester);
        await iGoHome(tester);
        await iTapInTheRow(tester, 'Test Movie', 'Latest in Movies');
        await iSeeThePageOf(tester, 'Test Movie');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A card in Latest opens its page''',
          success,
        );
      }
    });
    testWidgets(
        '''A row that fails says so, the others still show, and it can be tried again ('Latest in Movies', 'Test Movie')''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A row that fails says so, the others still show, and it can be tried again ('Latest in Movies', 'Test Movie')''');
        await bddSetUp(tester);
        await thereIsSomethingInEveryRow(tester);
        await theRowCannotBeLoaded(tester, 'Latest in Movies');
        await iGoHome(tester);
        await iSeeInTheRow(tester, 'Movies', 'My media');
        await theRowSays(tester, 'Latest in Movies',
            'Cannot reach http://jellyfin.test:8096. Check the address and that the server is running.');
        await theServerAnswersAgain(tester);
        await iTapRetryInTheRow(tester, 'Latest in Movies');
        await iSeeInTheRow(tester, 'Test Movie', 'Latest in Movies');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A row that fails says so, the others still show, and it can be tried again ('Latest in Movies', 'Test Movie')''',
          success,
        );
      }
    });
    testWidgets(
        '''A row that fails says so, the others still show, and it can be tried again ('Continue watching', 'Test Movie')''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A row that fails says so, the others still show, and it can be tried again ('Continue watching', 'Test Movie')''');
        await bddSetUp(tester);
        await thereIsSomethingInEveryRow(tester);
        await theRowCannotBeLoaded(tester, 'Continue watching');
        await iGoHome(tester);
        await iSeeInTheRow(tester, 'Movies', 'My media');
        await theRowSays(tester, 'Continue watching',
            'Cannot reach http://jellyfin.test:8096. Check the address and that the server is running.');
        await theServerAnswersAgain(tester);
        await iTapRetryInTheRow(tester, 'Continue watching');
        await iSeeInTheRow(tester, 'Test Movie', 'Continue watching');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A row that fails says so, the others still show, and it can be tried again ('Continue watching', 'Test Movie')''',
          success,
        );
      }
    });
    testWidgets(
        '''A row that fails says so, the others still show, and it can be tried again ('Next up', 'Test Show · S1:E2')''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A row that fails says so, the others still show, and it can be tried again ('Next up', 'Test Show · S1:E2')''');
        await bddSetUp(tester);
        await thereIsSomethingInEveryRow(tester);
        await theRowCannotBeLoaded(tester, 'Next up');
        await iGoHome(tester);
        await iSeeInTheRow(tester, 'Movies', 'My media');
        await theRowSays(tester, 'Next up',
            'Cannot reach http://jellyfin.test:8096. Check the address and that the server is running.');
        await theServerAnswersAgain(tester);
        await iTapRetryInTheRow(tester, 'Next up');
        await iSeeInTheRow(tester, 'Test Show · S1:E2', 'Next up');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A row that fails says so, the others still show, and it can be tried again ('Next up', 'Test Show · S1:E2')''',
          success,
        );
      }
    });
    testWidgets(
        '''A row that fails says so, the others still show, and it can be tried again ('Continue reading', 'Test Comic')''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A row that fails says so, the others still show, and it can be tried again ('Continue reading', 'Test Comic')''');
        await bddSetUp(tester);
        await thereIsSomethingInEveryRow(tester);
        await theRowCannotBeLoaded(tester, 'Continue reading');
        await iGoHome(tester);
        await iSeeInTheRow(tester, 'Movies', 'My media');
        await theRowSays(tester, 'Continue reading',
            'Cannot reach http://jellyfin.test:8096. Check the address and that the server is running.');
        await theServerAnswersAgain(tester);
        await iTapRetryInTheRow(tester, 'Continue reading');
        await iSeeInTheRow(tester, 'Test Comic', 'Continue reading');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A row that fails says so, the others still show, and it can be tried again ('Continue reading', 'Test Comic')''',
          success,
        );
      }
    });
    testWidgets(
        '''In <theme>, libraries that fail to load can be tried again ('Lanterna')''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''In <theme>, libraries that fail to load can be tried again ('Lanterna')''');
        await bddSetUp(tester);
        await theThemeIs(tester, 'Lanterna');
        await theListOfLibrariesCannotBeLoaded(tester);
        await iGoHome(tester);
        await iSee(tester,
            'Cannot reach http://jellyfin.test:8096. Check the address and that the server is running.');
        await theServerAnswersAgain(tester);
        await iTapRetry(tester);
        await iSeeTheLibraries(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''In <theme>, libraries that fail to load can be tried again ('Lanterna')''',
          success,
        );
      }
    });
    testWidgets(
        '''In <theme>, libraries that fail to load can be tried again ('Prime')''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''In <theme>, libraries that fail to load can be tried again ('Prime')''');
        await bddSetUp(tester);
        await theThemeIs(tester, 'Prime');
        await theListOfLibrariesCannotBeLoaded(tester);
        await iGoHome(tester);
        await iSee(tester,
            'Cannot reach http://jellyfin.test:8096. Check the address and that the server is running.');
        await theServerAnswersAgain(tester);
        await iTapRetry(tester);
        await iSeeTheLibraries(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''In <theme>, libraries that fail to load can be tried again ('Prime')''',
          success,
        );
      }
    });
    testWidgets('''In <theme>, no libraries says so ('Lanterna')''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''In <theme>, no libraries says so ('Lanterna')''');
        await bddSetUp(tester);
        await theThemeIs(tester, 'Lanterna');
        await thereAreNoLibraries(tester);
        await iGoHome(tester);
        await iSee(tester,
            'No libraries yet. Add one on the server, or ask its administrator for access.');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''In <theme>, no libraries says so ('Lanterna')''',
          success,
        );
      }
    });
    testWidgets('''In <theme>, no libraries says so ('Prime')''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''In <theme>, no libraries says so ('Prime')''');
        await bddSetUp(tester);
        await theThemeIs(tester, 'Prime');
        await thereAreNoLibraries(tester);
        await iGoHome(tester);
        await iSee(tester,
            'No libraries yet. Add one on the server, or ask its administrator for access.');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''In <theme>, no libraries says so ('Prime')''',
          success,
        );
      }
    });
    testWidgets('''In <theme>, pulling home down loads it again ('Lanterna')''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''In <theme>, pulling home down loads it again ('Lanterna')''');
        await bddSetUp(tester);
        await theThemeIs(tester, 'Lanterna');
        await iGoHome(tester);
        await isNextUp(tester, 'Episode 2');
        await iPullHomeDown(tester);
        await iSeeInTheRow(tester, 'Test Show · S1:E2', 'Next up');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''In <theme>, pulling home down loads it again ('Lanterna')''',
          success,
        );
      }
    });
    testWidgets('''In <theme>, pulling home down loads it again ('Prime')''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''In <theme>, pulling home down loads it again ('Prime')''');
        await bddSetUp(tester);
        await theThemeIs(tester, 'Prime');
        await iGoHome(tester);
        await isNextUp(tester, 'Episode 2');
        await iPullHomeDown(tester);
        await iSeeInTheRow(tester, 'Test Show · S1:E2', 'Next up');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''In <theme>, pulling home down loads it again ('Prime')''',
          success,
        );
      }
    });
    testWidgets('''A library opens as a grid, and Back returns home''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A library opens as a grid, and Back returns home''');
        await bddSetUp(tester);
        await iGoHome(tester);
        await iOpen(tester, 'Movies');
        await iSeeTheLibrary(tester, 'Movies');
        await iSee(tester, 'Test Movie');
        await iSee(tester, 'HEVC Movie');
        await iGoBack(tester);
        await iSeeHome(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A library opens as a grid, and Back returns home''',
          success,
        );
      }
    });
    testWidgets('''Lanterna keeps the plain layout''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Lanterna keeps the plain layout''');
        await bddSetUp(tester);
        await iGoHome(tester);
        await thereIsNoBarOfTabs(tester);
        await thereIsNoCarousel(tester);
        await iSeeInTheRow(tester, 'Movies', 'My media');
        await noRowHasArrows(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Lanterna keeps the plain layout''',
          success,
        );
      }
    });
  });
}
