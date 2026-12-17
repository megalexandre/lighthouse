// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import './hook/hooks.dart';
import './step/the_app_is_signed_in.dart';
import './step/the_app_runs_on_a.dart';
import './step/i_read.dart';
import './step/i_press_on_the_remote.dart';
import './step/the_reader_shows.dart';
import './step/i_am_back_on_the_books_page.dart';
import './step/the_bars_are_hidden.dart';
import './step/the_bars_are_shown.dart';
import './step/the_focus_is_on_the_ruler.dart';
import './step/the_book_is_still_open.dart';
import './step/under_the_ruler_i_see.dart';
import './step/i_press_on_the_remote_until_the_focus_is_on.dart';
import './step/i_see.dart';
import './step/the_contents_are_closed.dart';
import './step/the_focus_is_on.dart';
import './step/i_type_in_the_search.dart';
import './step/i_do_not_see.dart';
import './step/the_type_of_is.dart';
import './step/another_device_highlights.dart';
import './step/i_read_it_again.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''Reading on a TV''', () {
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

    testWidgets('''The arrows turn the pages, Back leaves the book''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''The arrows turn the pages, Back leaves the book''');
        await bddSetUp(tester);
        await iRead(tester, 'book-comic');
        await iPressOnTheRemote(tester, 'Right');
        await theReaderShows(tester, 'Page 2 of 5');
        await iPressOnTheRemote(tester, 'Left');
        await theReaderShows(tester, 'Page 1 of 5');
        await iPressOnTheRemote(tester, 'Back');
        await iAmBackOnTheBooksPage(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The arrows turn the pages, Back leaves the book''',
          success,
        );
      }
    });
    testWidgets('''The center brings the bars, Back hides them, then leaves''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''The center brings the bars, Back hides them, then leaves''');
        await bddSetUp(tester);
        await iRead(tester, 'book-epub');
        await theBarsAreHidden(tester);
        await iPressOnTheRemote(tester, 'Center');
        await theBarsAreShown(tester);
        await theFocusIsOnTheRuler(tester);
        await iPressOnTheRemote(tester, 'Back');
        await theBarsAreHidden(tester);
        await theBookIsStillOpen(tester);
        await iPressOnTheRemote(tester, 'Back');
        await iAmBackOnTheBooksPage(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The center brings the bars, Back hides them, then leaves''',
          success,
        );
      }
    });
    testWidgets('''On the ruler, left and right go from chapter to chapter''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''On the ruler, left and right go from chapter to chapter''');
        await bddSetUp(tester);
        await iRead(tester, 'book-epub');
        await iPressOnTheRemote(tester, 'Down');
        await iPressOnTheRemote(tester, 'Right');
        await theReaderShows(tester, 'Page 2 of 4');
        await underTheRulerISee(tester, 'Chapter One · 1 min left');
        await iPressOnTheRemote(tester, 'Right');
        await theReaderShows(tester, 'Page 3 of 4');
        await iPressOnTheRemote(tester, 'Left');
        await theReaderShows(tester, 'Page 2 of 4');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''On the ruler, left and right go from chapter to chapter''',
          success,
        );
      }
    });
    testWidgets('''A comic's ruler goes a tenth at a time, at least a page''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A comic's ruler goes a tenth at a time, at least a page''');
        await bddSetUp(tester);
        await iRead(tester, 'book-comic');
        await iPressOnTheRemote(tester, 'Center');
        await iPressOnTheRemote(tester, 'Right');
        await theReaderShows(tester, 'Page 2 of 5');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A comic's ruler goes a tenth at a time, at least a page''',
          success,
        );
      }
    });
    testWidgets('''A chapter picked from the contents, with the arrows''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A chapter picked from the contents, with the arrows''');
        await bddSetUp(tester);
        await iRead(tester, 'book-epub');
        await iPressOnTheRemote(tester, 'Center');
        await iPressOnTheRemote(tester, 'Up');
        await iPressOnTheRemoteUntilTheFocusIsOn(
            tester, 'Right', 'Contents and bookmarks');
        await iPressOnTheRemote(tester, 'Center');
        await iSee(tester, 'Chapter Three');
        await iPressOnTheRemoteUntilTheFocusIsOn(
            tester, 'Down', 'Chapter Three');
        await iPressOnTheRemote(tester, 'Center');
        await theContentsAreClosed(tester);
        await theReaderShows(tester, 'Page 4 of 4');
        await theBarsAreHidden(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A chapter picked from the contents, with the arrows''',
          success,
        );
      }
    });
    testWidgets(
        '''Back from the contents gives the focus back to their button''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Back from the contents gives the focus back to their button''');
        await bddSetUp(tester);
        await iRead(tester, 'book-epub');
        await iPressOnTheRemote(tester, 'Center');
        await iPressOnTheRemote(tester, 'Up');
        await iPressOnTheRemoteUntilTheFocusIsOn(
            tester, 'Right', 'Contents and bookmarks');
        await iPressOnTheRemote(tester, 'Center');
        await iPressOnTheRemote(tester, 'Back');
        await theContentsAreClosed(tester);
        await theFocusIsOn(tester, 'Contents and bookmarks');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Back from the contents gives the focus back to their button''',
          success,
        );
      }
    });
    testWidgets(
        '''The search: the center goes to the match, and walks the next ones''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''The search: the center goes to the match, and walks the next ones''');
        await bddSetUp(tester);
        await iRead(tester, 'book-epub');
        await iPressOnTheRemote(tester, 'Center');
        await iPressOnTheRemote(tester, 'Up');
        await iPressOnTheRemoteUntilTheFocusIsOn(
            tester, 'Right', 'Search in the book');
        await iPressOnTheRemote(tester, 'Center');
        await iTypeInTheSearch(tester, 'chapter');
        await iSee(tester, '6 in the book');
        await iPressOnTheRemote(tester, 'Down');
        await iPressOnTheRemote(tester, 'Center');
        await iSee(tester, '2 of 6');
        await theBarsAreHidden(tester);
        await theFocusIsOn(tester, 'Next match (Enter)');
        await iPressOnTheRemote(tester, 'Center');
        await iSee(tester, '3 of 6');
        await iPressOnTheRemote(tester, 'Back');
        await iDoNotSee(tester, '3 of 6');
        await theBookIsStillOpen(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The search: the center goes to the match, and walks the next ones''',
          success,
        );
      }
    });
    testWidgets(
        '''The display settings with the arrows, the font from a list''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''The display settings with the arrows, the font from a list''');
        await bddSetUp(tester);
        await iRead(tester, 'book-epub');
        await iPressOnTheRemote(tester, 'Center');
        await iPressOnTheRemote(tester, 'Up');
        await iPressOnTheRemoteUntilTheFocusIsOn(tester, 'Right', 'Display');
        await iPressOnTheRemote(tester, 'Center');
        await iPressOnTheRemoteUntilTheFocusIsOn(tester, 'Down', 'Noto Sans');
        await iPressOnTheRemote(tester, 'Center');
        await iPressOnTheRemote(tester, 'Down');
        await iPressOnTheRemote(tester, 'Down');
        await iPressOnTheRemote(tester, 'Center');
        await theTypeOfIs(tester, 'book-epub', 'Atkinson Hyperlegible');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The display settings with the arrows, the font from a list''',
          success,
        );
      }
    });
    testWidgets(
        '''Highlights made elsewhere are in the notes, and open their page''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Highlights made elsewhere are in the notes, and open their page''');
        await bddSetUp(tester);
        await iRead(tester, 'book-epub');
        await anotherDeviceHighlights(tester, 'first', 'blue');
        await iPressOnTheRemote(tester, 'Back');
        await iReadItAgain(tester);
        await iPressOnTheRemote(tester, 'Center');
        await iPressOnTheRemote(tester, 'Up');
        await iPressOnTheRemoteUntilTheFocusIsOn(
            tester, 'Right', 'Contents and bookmarks');
        await iPressOnTheRemote(tester, 'Center');
        await iPressOnTheRemote(tester, 'Up');
        await iPressOnTheRemoteUntilTheFocusIsOn(tester, 'Right', 'Notes');
        await iPressOnTheRemote(tester, 'Center');
        await iPressOnTheRemoteUntilTheFocusIsOn(tester, 'Down', 'first');
        await iPressOnTheRemote(tester, 'Center');
        await theContentsAreClosed(tester);
        await theReaderShows(tester, 'Page 2 of 4');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Highlights made elsewhere are in the notes, and open their page''',
          success,
        );
      }
    });
  });
}
