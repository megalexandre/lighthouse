// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import './hook/hooks.dart';
import './step/i_am_signed_in_as_a_new_user.dart';
import './step/i_open_from.dart';
import './step/i_download_it.dart';
import './step/i_play_what_i_downloaded.dart';
import './step/mpv_shows_the_external_subtitle_line.dart';
import './step/mpv_plays_the_file_on_this_device.dart';
import './step/i_search_for.dart';
import './step/i_open_the_result.dart';
import './step/the_book_is_on_this_device.dart';
import './step/i_read_it_again.dart';
import './step/the_reader_shows.dart';
import './step/i_restart_the_app.dart';
import './step/i_open_downloads.dart';
import './step/i_see.dart';
import './step/i_remove_all_downloads.dart';
import './step/nothing_is_left_on_this_device.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''Downloads''', () {
    Future<void> bddSetUp(WidgetTester tester) async {
      await iAmSignedInAsANewUser(tester);
    }

    Future<void> beforeEach(String title, [List<String>? tags]) async {
      await Hooks.beforeEach(title, tags);
    }

    Future<void> afterEach(String title, bool success,
        [List<String>? tags]) async {
      await Hooks.afterEach(title, success, tags);
    }

    testWidgets('''A downloaded movie plays from this device, subtitles too''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A downloaded movie plays from this device, subtitles too''');
        await bddSetUp(tester);
        await iOpenFrom(tester, 'Test Movie (2020)', 'Movies');
        await iDownloadIt(tester);
        await iPlayWhatIDownloaded(tester);
        await mpvShowsTheExternalSubtitleLine(tester, 'Português subtitle one');
        await mpvPlaysTheFileOnThisDevice(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A downloaded movie plays from this device, subtitles too''',
          success,
        );
      }
    });
    testWidgets('''A downloaded song plays from this device''', (tester) async {
      var success = true;
      try {
        await beforeEach('''A downloaded song plays from this device''');
        await bddSetUp(tester);
        await iSearchFor(tester, 'track 1');
        await iOpenTheResult(tester, 'Track 1');
        await iDownloadIt(tester);
        await iPlayWhatIDownloaded(tester);
        await mpvPlaysTheFileOnThisDevice(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A downloaded song plays from this device''',
          success,
        );
      }
    });
    testWidgets('''A downloaded book opens from this device''', (tester) async {
      var success = true;
      try {
        await beforeEach('''A downloaded book opens from this device''');
        await bddSetUp(tester);
        await iOpenFrom(tester, 'Test Comic', 'Books');
        await iDownloadIt(tester);
        await theBookIsOnThisDevice(tester);
        await iReadItAgain(tester);
        await theReaderShows(tester, 'Page 1 of 5');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A downloaded book opens from this device''',
          success,
        );
      }
    });
    testWidgets('''Downloads are there when the app opens again''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''Downloads are there when the app opens again''');
        await bddSetUp(tester);
        await iOpenFrom(tester, 'Test Movie (2020)', 'Movies');
        await iDownloadIt(tester);
        await iRestartTheApp(tester);
        await iOpenDownloads(tester);
        await iSee(tester, 'Test Movie (2020)');
        await iRemoveAllDownloads(tester);
        await nothingIsLeftOnThisDevice(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Downloads are there when the app opens again''',
          success,
        );
      }
    });
  });
}
