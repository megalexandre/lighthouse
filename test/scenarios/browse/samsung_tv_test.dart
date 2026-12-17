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
import './step/the_app_is_still_open.dart';
import './step/i_go_home.dart';
import './step/the_tv_closes_the_app.dart';
import './step/i_pick_in_the_profile_menu.dart';
import './step/the_focus_is_on.dart';
import './step/the_player_is_open.dart';
import './step/i_open_the_library.dart';
import './step/i_see_the_page_of.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''Samsung TV''', () {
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
        await theAppIsStillOpen(tester);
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
    testWidgets('''Back on home closes the app''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Back on home closes the app''');
        await bddSetUp(tester);
        await iGoHome(tester);
        await iPressOnTheRemote(tester, 'Back');
        await theTvClosesTheApp(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Back on home closes the app''',
          success,
        );
      }
    });
    testWidgets('''Back leaves Settings''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Back leaves Settings''');
        await bddSetUp(tester);
        await iGoHome(tester);
        await iPickInTheProfileMenu(tester, 'Settings');
        await iPressOnTheRemote(tester, 'Back');
        await iSeeHome(tester);
        await theAppIsStillOpen(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Back leaves Settings''',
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
    testWidgets('''The arrows move the focus, not the page''', (tester) async {
      var success = true;
      try {
        await beforeEach('''The arrows move the focus, not the page''');
        await bddSetUp(tester);
        await iGoHome(tester);
        await iPressOnTheRemote(tester, 'Down');
        await theFocusIsOn(tester, 'Test Movie');
        await iPressOnTheRemote(tester, 'Right');
        await theFocusIsOn(tester, 'HEVC Movie');
        await iPressOnTheRemote(tester, 'Left');
        await iPressOnTheRemote(tester, 'Up');
        await theFocusIsOn(tester, 'Play');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The arrows move the focus, not the page''',
          success,
        );
      }
    });
    testWidgets('''A library opens on its first card; the center opens it''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A library opens on its first card; the center opens it''');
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
          '''A library opens on its first card; the center opens it''',
          success,
        );
      }
    });
  });
}
