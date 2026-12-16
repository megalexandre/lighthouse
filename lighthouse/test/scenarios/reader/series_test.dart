// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import './hook/hooks.dart';
import './step/the_app_is_signed_in.dart';
import './step/the_reader_shows_one_page_at_a_time.dart';
import './step/i_read.dart';
import './step/i_do_not_see.dart';
import './step/i_press.dart';
import './step/i_see.dart';
import './step/i_stop_a_moment.dart';
import './step/the_server_has_as_read.dart';
import './step/i_tap.dart';
import './step/the_reader_shows.dart';
import './step/i_close_the_book.dart';
import './step/i_am_back_on_the_page_of.dart';
import './step/i_swipe_to_the_next_page.dart';
import './step/was_left_on_page_at_percent.dart';
import './step/i_am_back_on_the_books_page.dart';
import './step/the_window_is_by.dart';
import './step/i_pick_the_page_layout.dart';
import './step/i_pick_the_reading_direction.dart';
import './step/the_series_volumes_are_epubs.dart';
import './step/i_tap_the_full_screen_button.dart';
import './step/the_window_is_full_screen.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''On to the next volume''', () {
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

    testWidgets('''The last page offers the next volume''', (tester) async {
      var success = true;
      try {
        await beforeEach('''The last page offers the next volume''');
        await bddSetUp(tester);
        await iRead(tester, 'series-vol-1');
        await iDoNotSee(tester, 'NEXT IN THE SERIES');
        await iPress(tester, 'End');
        await iSee(tester, 'NEXT IN THE SERIES');
        await iSee(tester, 'Test Series Vol. 2');
        await iStopAMoment(tester);
        await theServerHasAsRead(tester, 'series-vol-1');
        await iTap(tester, 'Read now');
        await theReaderShows(tester, 'Page 1 of 5');
        await iSee(tester, 'Test Series Vol. 2');
        await iDoNotSee(tester, 'NEXT IN THE SERIES');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The last page offers the next volume''',
          success,
        );
      }
    });
    testWidgets(
        '''Turning past the last page opens the next volume, and Back leaves the series''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Turning past the last page opens the next volume, and Back leaves the series''');
        await bddSetUp(tester);
        await iRead(tester, 'series-vol-1');
        await iPress(tester, 'End');
        await iPress(tester, 'Right');
        await theReaderShows(tester, 'Page 1 of 5');
        await iSee(tester, 'Test Series Vol. 2');
        await iCloseTheBook(tester);
        await iAmBackOnThePageOf(tester, 'series-vol-1');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Turning past the last page opens the next volume, and Back leaves the series''',
          success,
        );
      }
    });
    testWidgets('''A swipe on the last page opens the next volume''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''A swipe on the last page opens the next volume''');
        await bddSetUp(tester);
        await iRead(tester, 'series-vol-2');
        await iPress(tester, 'End');
        await iSwipeToTheNextPage(tester);
        await theReaderShows(tester, 'Page 1 of 5');
        await iSee(tester, 'Test Series Vol. 3');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A swipe on the last page opens the next volume''',
          success,
        );
      }
    });
    testWidgets('''The next volume opens where it was left''', (tester) async {
      var success = true;
      try {
        await beforeEach('''The next volume opens where it was left''');
        await bddSetUp(tester);
        await wasLeftOnPageAtPercent(tester, 'series-vol-2', 3, 40);
        await iRead(tester, 'series-vol-1');
        await iPress(tester, 'End');
        await iPress(tester, 'Right');
        await theReaderShows(tester, 'Page 3 of 5');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The next volume opens where it was left''',
          success,
        );
      }
    });
    testWidgets('''The last volume has ended''', (tester) async {
      var success = true;
      try {
        await beforeEach('''The last volume has ended''');
        await bddSetUp(tester);
        await iRead(tester, 'series-vol-3');
        await iPress(tester, 'End');
        await iSee(tester, 'THE END');
        await iPress(tester, 'Right');
        await theReaderShows(tester, 'Page 5 of 5');
        await iTap(tester, 'Close book');
        await iAmBackOnTheBooksPage(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The last volume has ended''',
          success,
        );
      }
    });
    testWidgets('''A book loose in its library has ended''', (tester) async {
      var success = true;
      try {
        await beforeEach('''A book loose in its library has ended''');
        await bddSetUp(tester);
        await iRead(tester, 'book-comic');
        await iPress(tester, 'End');
        await iSee(tester, 'THE END');
        await iDoNotSee(tester, 'NEXT IN THE SERIES');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A book loose in its library has ended''',
          success,
        );
      }
    });
    testWidgets('''Hidden, the card stays hidden for that book''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''Hidden, the card stays hidden for that book''');
        await bddSetUp(tester);
        await iRead(tester, 'series-vol-1');
        await iPress(tester, 'End');
        await iTap(tester, 'Hide');
        await iDoNotSee(tester, 'NEXT IN THE SERIES');
        await iPress(tester, 'Left');
        await iPress(tester, 'Right');
        await theReaderShows(tester, 'Page 5 of 5');
        await iDoNotSee(tester, 'NEXT IN THE SERIES');
        await iPress(tester, 'Right');
        await iSee(tester, 'Test Series Vol. 2');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Hidden, the card stays hidden for that book''',
          success,
        );
      }
    });
    testWidgets('''Two pages: the last spread offers the next volume''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Two pages: the last spread offers the next volume''');
        await bddSetUp(tester);
        await theWindowIsBy(tester, 1600, 1000);
        await iRead(tester, 'series-vol-1');
        await iPickThePageLayout(tester, 'double');
        await iPress(tester, 'End');
        await theReaderShows(tester, 'Pages 4–5 of 5');
        await iSee(tester, 'NEXT IN THE SERIES');
        await iPress(tester, 'Right');
        await theReaderShows(tester, 'Page 1 of 5');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Two pages: the last spread offers the next volume''',
          success,
        );
      }
    });
    testWidgets('''A manga's reading direction goes on to the next volume''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A manga's reading direction goes on to the next volume''');
        await bddSetUp(tester);
        await theWindowIsBy(tester, 800, 600);
        await iRead(tester, 'series-vol-1');
        await iPickTheReadingDirection(tester, 'manga');
        await iPress(tester, 'End');
        await iPress(tester, 'Left');
        await iSee(tester, 'Test Series Vol. 2');
        await iPress(tester, 'Left');
        await theReaderShows(tester, 'Page 2 of 5');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A manga's reading direction goes on to the next volume''',
          success,
        );
      }
    });
    testWidgets('''The next volume of EPUBs is laid out too''', (tester) async {
      var success = true;
      try {
        await beforeEach('''The next volume of EPUBs is laid out too''');
        await bddSetUp(tester);
        await theSeriesVolumesAreEpubs(tester);
        await iRead(tester, 'series-vol-1');
        await iPress(tester, 'End');
        await iPress(tester, 'Right');
        await iSee(tester, 'Test Series Vol. 2');
        await theReaderShows(tester, 'Page 1 of 4');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The next volume of EPUBs is laid out too''',
          success,
        );
      }
    });
    testWidgets(
        '''The next volume opens as the last one was read: in full screen''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''The next volume opens as the last one was read: in full screen''');
        await bddSetUp(tester);
        await iRead(tester, 'series-vol-1');
        await iTapTheFullScreenButton(tester);
        await iPress(tester, 'End');
        await iPress(tester, 'Right');
        await iSee(tester, 'Test Series Vol. 2');
        await theWindowIsFullScreen(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The next volume opens as the last one was read: in full screen''',
          success,
        );
      }
    });
  });
}
