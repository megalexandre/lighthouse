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
import './step/i_go_home.dart';
import './step/i_pick_in_the_profile_menu.dart';
import './step/i_see_settings.dart';
import './step/i_do_not_see.dart';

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
  });
}
