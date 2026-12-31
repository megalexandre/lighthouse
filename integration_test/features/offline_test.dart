// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import './hook/hooks.dart';
import './step/i_am_signed_in_as_a_new_user_through_a_proxy.dart';
import './step/i_open_from.dart';
import './step/i_download_it.dart';
import './step/the_server_goes_away.dart';
import './step/i_restart_the_app.dart';
import './step/i_see_the_connection_banner.dart';
import './step/i_open_the_download.dart';
import './step/i_play_what_i_downloaded.dart';
import './step/mpv_plays_the_file_on_this_device.dart';
import './step/i_pause_after_seconds_and_leave_the_player.dart';
import './step/continue_watching_has.dart';
import './step/the_server_is_back.dart';
import './step/the_connection_banner_is_gone.dart';
import './step/the_server_comes_to_have_the_place_where_i_paused.dart';
import './step/i_search_for.dart';
import './step/i_open_the_result.dart';
import './step/the_server_has_as_watched.dart';
import './step/i_read_it_again.dart';
import './step/i_turn_the_page_with_the_right_arrow_key.dart';
import './step/the_reader_shows.dart';
import './step/i_close_the_book.dart';
import './step/the_server_comes_to_keep_page_of.dart';
import './step/i_download_all_of_it_files.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''Without a connection''', () {
    Future<void> bddSetUp(WidgetTester tester) async {
      await iAmSignedInAsANewUserThroughAProxy(tester);
    }

    Future<void> beforeEach(String title, [List<String>? tags]) async {
      await Hooks.beforeEach(title, tags);
    }

    Future<void> afterEach(String title, bool success,
        [List<String>? tags]) async {
      await Hooks.afterEach(title, success, tags);
    }

    testWidgets('''A movie watched without the server is known there later''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A movie watched without the server is known there later''');
        await bddSetUp(tester);
        await iOpenFrom(tester, 'Test Movie (2020)', 'Movies');
        await iDownloadIt(tester);
        await theServerGoesAway(tester);
        await iRestartTheApp(tester);
        await iSeeTheConnectionBanner(tester);
        await iOpenTheDownload(tester, 'Test Movie (2020)');
        await iPlayWhatIDownloaded(tester);
        await mpvPlaysTheFileOnThisDevice(tester);
        await iPauseAfterSecondsAndLeaveThePlayer(tester, 3);
        await iRestartTheApp(tester);
        await continueWatchingHas(tester, 'Test Movie (2020)');
        await theServerIsBack(tester);
        await theConnectionBannerIsGone(tester);
        await theServerComesToHaveThePlaceWhereIPaused(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A movie watched without the server is known there later''',
          success,
        );
      }
    });
    testWidgets('''A song heard without the server counts there later''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A song heard without the server counts there later''');
        await bddSetUp(tester);
        await iSearchFor(tester, 'track 1');
        await iOpenTheResult(tester, 'Track 1');
        await iDownloadIt(tester);
        await theServerGoesAway(tester);
        await iRestartTheApp(tester);
        await iOpenTheDownload(tester, 'Test Album');
        await iOpenTheDownload(tester, 'Track 1');
        await mpvPlaysTheFileOnThisDevice(tester);
        await theServerIsBack(tester);
        await theServerHasAsWatched(tester, 'Track 1');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A song heard without the server counts there later''',
          success,
        );
      }
    });
    testWidgets('''A book read without the server keeps its page there later''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A book read without the server keeps its page there later''');
        await bddSetUp(tester);
        await iOpenFrom(tester, 'Test Comic', 'Books');
        await iDownloadIt(tester);
        await theServerGoesAway(tester);
        await iRestartTheApp(tester);
        await iOpenTheDownload(tester, 'Test Author');
        await iOpenTheDownload(tester, 'Test Comic');
        await iReadItAgain(tester);
        await iTurnThePageWithTheRightArrowKey(tester);
        await theReaderShows(tester, 'Page 2 of 5');
        await iCloseTheBook(tester);
        await theServerIsBack(tester);
        await theServerComesToKeepPageOf(tester, 2, 'Test Comic');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A book read without the server keeps its page there later''',
          success,
        );
      }
    });
    testWidgets('''A series downloaded whole is there without the server''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A series downloaded whole is there without the server''');
        await bddSetUp(tester);
        await iOpenFrom(tester, 'Test Show', 'Shows');
        await iDownloadAllOfItFiles(tester, 3);
        await theServerGoesAway(tester);
        await iRestartTheApp(tester);
        await iOpenTheDownload(tester, 'Test Show');
        await iPlayWhatIDownloaded(tester);
        await mpvPlaysTheFileOnThisDevice(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A series downloaded whole is there without the server''',
          success,
        );
      }
    });
  });
}
