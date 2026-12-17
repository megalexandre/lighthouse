// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import './hook/hooks.dart';
import './step/the_app_is_signed_in.dart';
import './step/the_window_is_by.dart';
import './step/i_read.dart';
import './step/i_press.dart';
import './step/the_reader_shows.dart';
import './step/i_pick_the_reading_direction.dart';
import './step/i_tap_the_edge.dart';
import './step/i_swipe_the_page_to_the.dart';
import './step/the_page_button_is_on_the.dart';
import './step/i_tap_the_button.dart';
import './step/the_spreads_first_page_is_on_the.dart';
import './step/i_close_the_book.dart';
import './step/i_read_it_again.dart';
import './step/i_open_the_display_settings.dart';
import './step/i_do_not_see.dart';
import './step/a_manga_as_read_from_right_to_left.dart';
import './step/i_pick_the_page_layout.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''Reading direction''', () {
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

    testWidgets('''Left to right unless chosen otherwise''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Left to right unless chosen otherwise''');
        await bddSetUp(tester);
        await theWindowIsBy(tester, 800, 600);
        await iRead(tester, 'book-comic');
        await iPress(tester, 'Right');
        await theReaderShows(tester, 'Page 2 of 5');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Left to right unless chosen otherwise''',
          success,
        );
      }
    });
    testWidgets('''A manga goes on to the left''', (tester) async {
      var success = true;
      try {
        await beforeEach('''A manga goes on to the left''');
        await bddSetUp(tester);
        await theWindowIsBy(tester, 800, 600);
        await iRead(tester, 'book-comic');
        await iPickTheReadingDirection(tester, 'manga');
        await iPress(tester, 'Left');
        await theReaderShows(tester, 'Page 2 of 5');
        await iTapTheEdge(tester, 'left');
        await theReaderShows(tester, 'Page 3 of 5');
        await iTapTheEdge(tester, 'right');
        await theReaderShows(tester, 'Page 2 of 5');
        await iPress(tester, 'Right');
        await theReaderShows(tester, 'Page 1 of 5');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A manga goes on to the left''',
          success,
        );
      }
    });
    testWidgets('''A manga's page lifts from its left edge''', (tester) async {
      var success = true;
      try {
        await beforeEach('''A manga's page lifts from its left edge''');
        await bddSetUp(tester);
        await theWindowIsBy(tester, 800, 600);
        await iRead(tester, 'book-comic');
        await iPickTheReadingDirection(tester, 'manga');
        await iSwipeThePageToThe(tester, 'right');
        await theReaderShows(tester, 'Page 2 of 5');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A manga's page lifts from its left edge''',
          success,
        );
      }
    });
    testWidgets('''A manga's next page button is on the left''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''A manga's next page button is on the left''');
        await bddSetUp(tester);
        await theWindowIsBy(tester, 800, 600);
        await iRead(tester, 'book-comic');
        await iPickTheReadingDirection(tester, 'manga');
        await thePageButtonIsOnThe(tester, 'next', 'left');
        await iTapTheButton(tester, 'Next page');
        await theReaderShows(tester, 'Page 2 of 5');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A manga's next page button is on the left''',
          success,
        );
      }
    });
    testWidgets(
        '''Two pages of a manga: the cover alone on the left, the first page on the right''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Two pages of a manga: the cover alone on the left, the first page on the right''');
        await bddSetUp(tester);
        await theWindowIsBy(tester, 1600, 1000);
        await iRead(tester, 'book-comic');
        await iPickTheReadingDirection(tester, 'manga');
        await iPress(tester, 'Left');
        await theReaderShows(tester, 'Pages 2–3 of 5');
        await theSpreadsFirstPageIsOnThe(tester, 'right');
        await iPress(tester, 'Right');
        await iPress(tester, 'Right');
        await theReaderShows(tester, 'Page 1 of 5');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Two pages of a manga: the cover alone on the left, the first page on the right''',
          success,
        );
      }
    });
    testWidgets('''Kept for that book only''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Kept for that book only''');
        await bddSetUp(tester);
        await theWindowIsBy(tester, 800, 600);
        await iRead(tester, 'book-comic');
        await iPickTheReadingDirection(tester, 'manga');
        await iCloseTheBook(tester);
        await iReadItAgain(tester);
        await iPress(tester, 'Left');
        await theReaderShows(tester, 'Page 2 of 5');
        await iRead(tester, 'book-pdf');
        await iPress(tester, 'Right');
        await theReaderShows(tester, 'Page 2 of 5');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Kept for that book only''',
          success,
        );
      }
    });
    testWidgets('''No reading direction for an EPUB of text''', (tester) async {
      var success = true;
      try {
        await beforeEach('''No reading direction for an EPUB of text''');
        await bddSetUp(tester);
        await iRead(tester, 'book-epub');
        await iOpenTheDisplaySettings(tester);
        await iDoNotSee(tester, 'Reading direction');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''No reading direction for an EPUB of text''',
          success,
        );
      }
    });
    testWidgets(
        '''A manga that says so opens right to left, in <format> ('cbz')''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A manga that says so opens right to left, in <format> ('cbz')''');
        await bddSetUp(tester);
        await aMangaAsReadFromRightToLeft(tester, 'book-manga', 'cbz');
        await iRead(tester, 'book-manga');
        await iPickThePageLayout(tester, 'single');
        await iPress(tester, 'Left');
        await theReaderShows(tester, 'Page 2 of 3');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A manga that says so opens right to left, in <format> ('cbz')''',
          success,
        );
      }
    });
    testWidgets(
        '''A manga that says so opens right to left, in <format> ('epub')''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A manga that says so opens right to left, in <format> ('epub')''');
        await bddSetUp(tester);
        await aMangaAsReadFromRightToLeft(tester, 'book-manga', 'epub');
        await iRead(tester, 'book-manga');
        await iPickThePageLayout(tester, 'single');
        await iPress(tester, 'Left');
        await theReaderShows(tester, 'Page 2 of 3');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A manga that says so opens right to left, in <format> ('epub')''',
          success,
        );
      }
    });
  });
}
