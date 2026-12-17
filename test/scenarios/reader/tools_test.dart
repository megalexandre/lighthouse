// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import './hook/hooks.dart';
import './step/the_app_is_signed_in.dart';
import './step/the_reader_shows_one_page_at_a_time.dart';
import './step/i_read_past_its_cover.dart';
import './step/under_the_ruler_i_see.dart';
import './step/the_reader_shows.dart';
import './step/i_read.dart';
import './step/i_point_at_the_end_of_the_ruler.dart';
import './step/i_see.dart';
import './step/i_search_the_book_for.dart';
import './step/i_go_to_result.dart';
import './step/i_press.dart';
import './step/i_do_not_see.dart';
import './step/the_book_is_still_open.dart';
import './step/i_do_not_see_a_button.dart';
import './step/i_go_to_page.dart';
import './step/i_see_a_button.dart';
import './step/the_page_wears_a_bookmark_ribbon.dart';
import './step/the_page_wears_no_bookmark_ribbon.dart';
import './step/the_display_settings_show_for.dart';
import './step/i_hold.dart';
import './step/the_shortcut_hints_are_shown.dart';
import './step/i_let_go_of.dart';
import './step/the_shortcut_hints_are_hidden.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''Reader tools''', () {
    Future<void> bddSetUp(WidgetTester tester) async {
      await theAppIsSignedIn(tester);
      await theReaderShowsOnePageAtATime(tester);
    }

    Future<void> beforeEach(String title, [List<String>? tags]) async {
      await Hooks.beforeEach(title, tags);
    }

    Future<void> afterEach(String title, bool success,
        [List<String>? tags]) async {
      await Hooks.afterEach(title, success, tags);
    }

    testWidgets('''Under the ruler, the chapter and the time left in it''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Under the ruler, the chapter and the time left in it''');
        await bddSetUp(tester);
        await iReadPastItsCover(tester, 'book-epub');
        await underTheRulerISee(tester, 'Chapter One · 1 min left');
        await theReaderShows(tester, 'Page 2 of 4');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Under the ruler, the chapter and the time left in it''',
          success,
        );
      }
    });
    testWidgets(
        '''The ruler shows the page under the mouse before going there''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''The ruler shows the page under the mouse before going there''');
        await bddSetUp(tester);
        await iRead(tester, 'book-epub');
        await iPointAtTheEndOfTheRuler(tester);
        await iSee(tester, 'Page 4 of 4');
        await theReaderShows(tester, 'Page 1 of 4');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The ruler shows the page under the mouse before going there''',
          success,
        );
      }
    });
    testWidgets(
        '''The search lists the matches; Enter walks them, Esc ends the search''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''The search lists the matches; Enter walks them, Esc ends the search''');
        await bddSetUp(tester);
        await iRead(tester, 'book-epub');
        await iSearchTheBookFor(tester, 'chapter');
        await iSee(tester, '6 in the book');
        await iGoToResult(tester, 3);
        await theReaderShows(tester, 'Page 3 of 4');
        await iSee(tester, '3 of 6');
        await iPress(tester, 'Enter');
        await iSee(tester, '4 of 6');
        await iPress(tester, 'Esc');
        await iDoNotSee(tester, '4 of 6');
        await theBookIsStillOpen(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The search lists the matches; Enter walks them, Esc ends the search''',
          success,
        );
      }
    });
    testWidgets('''Upper case and accents make no difference to the search''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Upper case and accents make no difference to the search''');
        await bddSetUp(tester);
        await iRead(tester, 'book-epub');
        await iSearchTheBookFor(tester, 'THÉ ÉND');
        await iSee(tester, '1 in the book');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Upper case and accents make no difference to the search''',
          success,
        );
      }
    });
    testWidgets('''A comic has no words to search''', (tester) async {
      var success = true;
      try {
        await beforeEach('''A comic has no words to search''');
        await bddSetUp(tester);
        await iRead(tester, 'book-comic');
        await iDoNotSeeAButton(tester, 'Search in the book');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A comic has no words to search''',
          success,
        );
      }
    });
    testWidgets('''G goes to a page, by its number or a percentage''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''G goes to a page, by its number or a percentage''');
        await bddSetUp(tester);
        await iRead(tester, 'book-comic');
        await iGoToPage(tester, '4');
        await theReaderShows(tester, 'Page 4 of 5');
        await iSee(tester, '80%');
        await iGoToPage(tester, '0%');
        await theReaderShows(tester, 'Page 1 of 5');
        await iGoToPage(tester, '9');
        await iSee(tester, 'Not a page of this book');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''G goes to a page, by its number or a percentage''',
          success,
        );
      }
    });
    testWidgets(
        '''B bookmarks the page, which wears a ribbon; T opens the contents''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''B bookmarks the page, which wears a ribbon; T opens the contents''');
        await bddSetUp(tester);
        await iReadPastItsCover(tester, 'book-epub');
        await iPress(tester, 'B');
        await iSeeAButton(tester, 'Remove bookmark');
        await thePageWearsABookmarkRibbon(tester);
        await iPress(tester, 'B');
        await thePageWearsNoBookmarkRibbon(tester);
        await iPress(tester, 'T');
        await iSee(tester, 'Chapter Three');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''B bookmarks the page, which wears a ribbon; T opens the contents''',
          success,
        );
      }
    });
    testWidgets('''A opens the display settings''', (tester) async {
      var success = true;
      try {
        await beforeEach('''A opens the display settings''');
        await bddSetUp(tester);
        await iRead(tester, 'book-epub');
        await iPress(tester, 'A');
        await theDisplaySettingsShowFor(tester, '100%', 'Font size');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A opens the display settings''',
          success,
        );
      }
    });
    testWidgets(
        '''Holding ? shows every control's key; letting go hides them''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Holding ? shows every control's key; letting go hides them''');
        await bddSetUp(tester);
        await iRead(tester, 'book-comic');
        await iHold(tester, '?');
        await theShortcutHintsAreShown(tester);
        await iSee(tester, 'Release ? or press Esc to hide them');
        await iLetGoOf(tester, '?');
        await theShortcutHintsAreHidden(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Holding ? shows every control's key; letting go hides them''',
          success,
        );
      }
    });
  });
}
