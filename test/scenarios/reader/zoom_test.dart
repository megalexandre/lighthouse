// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import './hook/hooks.dart';
import './step/the_app_is_signed_in.dart';
import './step/the_reader_shows_one_page_at_a_time.dart';
import './step/i_read.dart';
import './step/i_double_tap_the_middle.dart';
import './step/the_page_is_zoomed_in.dart';
import './step/the_bars_are_shown.dart';
import './step/the_page_is_at_rest.dart';
import './step/i_pinch_the_page.dart';
import './step/i_drag_the_zoomed_page_px_to_the_left.dart';
import './step/the_reader_shows.dart';
import './step/the_zoomed_page_shows_its_edge.dart';
import './step/i_press.dart';
import './step/the_book_is_still_open.dart';
import './step/i_scroll_the_mouse_wheel_with_ctrl.dart';
import './step/i_scroll_the_mouse_wheel.dart';
import './step/i_swipe_two_fingers_on_the_touchpad_with_ctrl.dart';
import './step/i_point_the_mouse_at_the_page.dart';
import './step/the_mouse_cursor_is.dart';
import './step/i_start_dragging_the_page_with_the_mouse.dart';
import './step/i_let_go_of_the_mouse_button.dart';
import './step/i_do_not_see_a_button.dart';
import './step/the_app_runs_on_a.dart';
import './step/i_tap_the_middle.dart';
import './step/i_tap_the_button.dart';
import './step/the_bars_are_hidden.dart';
import './step/i_use_the_phones_back.dart';
import './step/i_press_on_the_remote.dart';
import './step/i_press_on_the_remote_until_the_focus_is_on.dart';
import './step/a_manga_as_with_a_page_then_a_double_page.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''Zooming in on a page''', () {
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

    testWidgets('''A double tap in the middle zooms in, another goes back''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A double tap in the middle zooms in, another goes back''');
        await bddSetUp(tester);
        await iRead(tester, 'book-comic');
        await iDoubleTapTheMiddle(tester);
        await thePageIsZoomedIn(tester);
        await theBarsAreShown(tester);
        await iDoubleTapTheMiddle(tester);
        await thePageIsAtRest(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A double tap in the middle zooms in, another goes back''',
          success,
        );
      }
    });
    testWidgets(
        '''A pinch zooms in; a drag then moves the page, not to the next''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A pinch zooms in; a drag then moves the page, not to the next''');
        await bddSetUp(tester);
        await iRead(tester, 'book-comic');
        await iPinchThePage(tester, 'apart');
        await thePageIsZoomedIn(tester);
        await iDragTheZoomedPagePxToTheLeft(tester, 2000);
        await theReaderShows(tester, 'Page 1 of 5');
        await theZoomedPageShowsItsEdge(tester, 'right');
        await iPinchThePage(tester, 'together');
        await thePageIsAtRest(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A pinch zooms in; a drag then moves the page, not to the next''',
          success,
        );
      }
    });
    testWidgets('''The keys zoom, the arrows move the page, then turn it''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''The keys zoom, the arrows move the page, then turn it''');
        await bddSetUp(tester);
        await iRead(tester, 'book-comic');
        await iPress(tester, '+');
        await thePageIsZoomedIn(tester);
        await iPress(tester, 'Right');
        await theReaderShows(tester, 'Page 1 of 5');
        await theZoomedPageShowsItsEdge(tester, 'right');
        await iPress(tester, 'Right');
        await theReaderShows(tester, 'Page 2 of 5');
        await thePageIsAtRest(tester);
        await iPress(tester, '+');
        await iPress(tester, '-');
        await thePageIsAtRest(tester);
        await iPress(tester, '+');
        await iPress(tester, '0');
        await thePageIsAtRest(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The keys zoom, the arrows move the page, then turn it''',
          success,
        );
      }
    });
    testWidgets('''Esc lets go of the zoom before it leaves the book''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Esc lets go of the zoom before it leaves the book''');
        await bddSetUp(tester);
        await iRead(tester, 'book-comic');
        await iPress(tester, '+');
        await iPress(tester, 'Esc');
        await thePageIsAtRest(tester);
        await theBookIsStillOpen(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Esc lets go of the zoom before it leaves the book''',
          success,
        );
      }
    });
    testWidgets(
        '''Ctrl and the wheel zoom; the wheel alone moves the zoomed page''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Ctrl and the wheel zoom; the wheel alone moves the zoomed page''');
        await bddSetUp(tester);
        await iRead(tester, 'book-pdf');
        await iScrollTheMouseWheelWithCtrl(tester, 'up');
        await thePageIsZoomedIn(tester);
        await iScrollTheMouseWheel(tester, 'down');
        await theReaderShows(tester, 'Page 1 of 5');
        await iScrollTheMouseWheelWithCtrl(tester, 'down');
        await thePageIsAtRest(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Ctrl and the wheel zoom; the wheel alone moves the zoomed page''',
          success,
        );
      }
    });
    testWidgets(
        '''Ctrl and two fingers on a touchpad zoom, as Ctrl and the wheel''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Ctrl and two fingers on a touchpad zoom, as Ctrl and the wheel''');
        await bddSetUp(tester);
        await iRead(tester, 'book-comic');
        await iSwipeTwoFingersOnTheTouchpadWithCtrl(tester, 'down');
        await thePageIsZoomedIn(tester);
        await theReaderShows(tester, 'Page 1 of 5');
        await iSwipeTwoFingersOnTheTouchpadWithCtrl(tester, 'up');
        await thePageIsAtRest(tester);
        await theReaderShows(tester, 'Page 1 of 5');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Ctrl and two fingers on a touchpad zoom, as Ctrl and the wheel''',
          success,
        );
      }
    });
    testWidgets(
        '''Over a zoomed page the mouse is a hand, closed while it drags''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Over a zoomed page the mouse is a hand, closed while it drags''');
        await bddSetUp(tester);
        await iRead(tester, 'book-comic');
        await iPointTheMouseAtThePage(tester);
        await theMouseCursorIs(tester, 'basic');
        await iPress(tester, '+');
        await theMouseCursorIs(tester, 'grab');
        await iStartDraggingThePageWithTheMouse(tester);
        await theMouseCursorIs(tester, 'grabbing');
        await iLetGoOfTheMouseButton(tester);
        await theMouseCursorIs(tester, 'grab');
        await iPress(tester, '0');
        await theMouseCursorIs(tester, 'basic');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Over a zoomed page the mouse is a hand, closed while it drags''',
          success,
        );
      }
    });
    testWidgets('''Another page shows whole''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Another page shows whole''');
        await bddSetUp(tester);
        await iRead(tester, 'book-comic');
        await iPress(tester, '+');
        await iPress(tester, 'End');
        await theReaderShows(tester, 'Page 5 of 5');
        await thePageIsAtRest(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Another page shows whole''',
          success,
        );
      }
    });
    testWidgets('''An EPUB of text does not zoom''', (tester) async {
      var success = true;
      try {
        await beforeEach('''An EPUB of text does not zoom''');
        await bddSetUp(tester);
        await iRead(tester, 'book-epub');
        await iDoNotSeeAButton(tester, 'Zoom in');
        await iPress(tester, '+');
        await thePageIsAtRest(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''An EPUB of text does not zoom''',
          success,
        );
      }
    });
    testWidgets('''On a phone, the button zooms in and Back lets go''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''On a phone, the button zooms in and Back lets go''');
        await bddSetUp(tester);
        await theAppRunsOnA(tester, 'phone');
        await iRead(tester, 'book-comic');
        await iTapTheMiddle(tester);
        await iTapTheButton(tester, 'Zoom in');
        await thePageIsZoomedIn(tester);
        await theBarsAreHidden(tester);
        await iUseThePhonesBack(tester);
        await thePageIsAtRest(tester);
        await theBookIsStillOpen(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''On a phone, the button zooms in and Back lets go''',
          success,
        );
      }
    });
    testWidgets(
        '''On a TV, the zoom button, the arrows move the page, Back lets go''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''On a TV, the zoom button, the arrows move the page, Back lets go''');
        await bddSetUp(tester);
        await theAppRunsOnA(tester, 'TV');
        await iRead(tester, 'book-comic');
        await iPressOnTheRemote(tester, 'Center');
        await iPressOnTheRemote(tester, 'Up');
        await iPressOnTheRemoteUntilTheFocusIsOn(tester, 'Right', 'Zoom in');
        await iPressOnTheRemote(tester, 'Center');
        await thePageIsZoomedIn(tester);
        await theBarsAreHidden(tester);
        await iPressOnTheRemote(tester, 'Down');
        await theBarsAreHidden(tester);
        await iPressOnTheRemote(tester, 'Right');
        await theReaderShows(tester, 'Page 1 of 5');
        await iPressOnTheRemote(tester, 'Back');
        await thePageIsAtRest(tester);
        await theBookIsStillOpen(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''On a TV, the zoom button, the arrows move the page, Back lets go''',
          success,
        );
      }
    });
    testWidgets('''A manga made into an EPUB zooms, as a comic''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''A manga made into an EPUB zooms, as a comic''');
        await bddSetUp(tester);
        await aMangaAsWithAPageThenADoublePage(tester, 'book-manga', 'epub');
        await iRead(tester, 'book-manga');
        await iDoubleTapTheMiddle(tester);
        await thePageIsZoomedIn(tester);
        await iDoubleTapTheMiddle(tester);
        await thePageIsAtRest(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A manga made into an EPUB zooms, as a comic''',
          success,
        );
      }
    });
  });
}
