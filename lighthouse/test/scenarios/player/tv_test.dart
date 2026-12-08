// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import './hook/hooks.dart';
import './step/the_app_is_signed_in.dart';
import './step/the_app_runs_on_a.dart';
import './step/i_play.dart';
import './step/i_press_on_the_remote.dart';
import './step/it_is_paused.dart';
import './step/it_is_playing.dart';
import './step/it_is_at_seconds.dart';
import './step/seconds_have_played.dart';
import './step/i_am_back_on_the_page_of.dart';
import './step/the_server_is_told_stopped_at_seconds.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''Playing on a TV''', () {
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

    testWidgets('''Play/Pause pauses and plays''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Play/Pause pauses and plays''');
        await bddSetUp(tester);
        await iPlay(tester, 'movie-1');
        await iPressOnTheRemote(tester, 'Play/Pause');
        await itIsPaused(tester);
        await iPressOnTheRemote(tester, 'Play/Pause');
        await itIsPlaying(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Play/Pause pauses and plays''',
          success,
        );
      }
    });
    testWidgets('''Fast forward and rewind seek a minute''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Fast forward and rewind seek a minute''');
        await bddSetUp(tester);
        await iPlay(tester, 'movie-1');
        await iPressOnTheRemote(tester, 'Fast forward');
        await itIsAtSeconds(tester, 60);
        await iPressOnTheRemote(tester, 'Rewind');
        await itIsAtSeconds(tester, 0);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Fast forward and rewind seek a minute''',
          success,
        );
      }
    });
    testWidgets('''Back saves the place and leaves the player''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''Back saves the place and leaves the player''');
        await bddSetUp(tester);
        await iPlay(tester, 'movie-1');
        await secondsHavePlayed(tester, 42);
        await iPressOnTheRemote(tester, 'Back');
        await iAmBackOnThePageOf(tester, 'Test Movie');
        await theServerIsToldStoppedAtSeconds(tester, 'movie-1', 42);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Back saves the place and leaves the player''',
          success,
        );
      }
    });
  });
}
