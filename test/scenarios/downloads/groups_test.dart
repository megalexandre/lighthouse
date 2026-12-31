// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import './hook/hooks.dart';
import './step/the_app_is_signed_in.dart';
import './step/the_server_lets_me_download_the_episodes_of_gb_each.dart';
import './step/i_open_the_page_of.dart';
import './step/i_tap_the_download_button.dart';
import './step/i_see.dart';
import './step/is_not_being_downloaded.dart';
import './step/i_tap.dart';
import './step/the_download_button_says.dart';
import './step/all_of_has_come.dart';
import './step/percent_of_has_come.dart';
import './step/is_being_downloaded.dart';
import './step/is_downloaded.dart';
import './step/is_watched.dart';
import './step/the_device_has_gb_free.dart';
import './step/a_message_says_there_is_no_room.dart';
import './step/is_on_its_way.dart';
import './step/is_still_on_the_device.dart';
import './step/i_confirm_the_removal.dart';
import './step/nothing_is_kept_on_the_device.dart';
import './step/the_server_is_away.dart';
import './step/i_do_not_see.dart';
import './step/the_server_lets_me_download_the_songs.dart';
import './step/the_server_lets_me_download_the_books_of_the_series.dart';
import './step/i_open_the_series_of_books.dart';
import './step/i_open_downloads.dart';
import './step/the_app_runs_on_a.dart';
import './step/i_open_the_library.dart';
import './step/i_longpress.dart';
import './step/i_tap_the_button.dart';
import './step/nothing_is_being_downloaded.dart';
import './step/the_server_does_not_let_me_download.dart';
import './step/there_is_no_download_button.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''Downloads of a whole series''', () {
    Future<void> bddSetUp(WidgetTester tester) async {
      await theAppIsSignedIn(tester);
      await theServerLetsMeDownloadTheEpisodesOfGbEach(tester, 1);
    }

    Future<void> beforeEach(String title, [List<String>? tags]) async {
      await Hooks.beforeEach(title, tags);
    }

    Future<void> afterEach(String title, bool success,
        [List<String>? tags]) async {
      await Hooks.afterEach(title, success, tags);
    }

    testWidgets('''A series is downloaded whole''', (tester) async {
      var success = true;
      try {
        await beforeEach('''A series is downloaded whole''');
        await bddSetUp(tester);
        await iOpenThePageOf(tester, 'Test Show');
        await iTapTheDownloadButton(tester);
        await iSee(tester, '3 episodes · 3.0 GB');
        await isNotBeingDownloaded(tester, 'Episode 1');
        await iTap(tester, 'Download all');
        await theDownloadButtonSays(tester, 'In queue · 0 of 3');
        await allOfHasCome(tester, 'Episode 1');
        await percentOfHasCome(tester, 50, 'Episode 2');
        await theDownloadButtonSays(tester, 'Downloading · 1 of 3');
        await allOfHasCome(tester, 'Episode 2');
        await allOfHasCome(tester, 'Episode 3');
        await theDownloadButtonSays(tester, '3 downloaded');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A series is downloaded whole''',
          success,
        );
      }
    });
    testWidgets('''A season is, too''', (tester) async {
      var success = true;
      try {
        await beforeEach('''A season is, too''');
        await bddSetUp(tester);
        await iOpenThePageOf(tester, 'Season 1');
        await iTapTheDownloadButton(tester);
        await iTap(tester, 'Download all');
        await isBeingDownloaded(tester, 'Episode 3');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A season is, too''',
          success,
        );
      }
    });
    testWidgets('''Only what is missing''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Only what is missing''');
        await bddSetUp(tester);
        await isDownloaded(tester, 'Episode 1');
        await iOpenThePageOf(tester, 'Test Show');
        await theDownloadButtonSays(tester, '1 downloaded');
        await iTapTheDownloadButton(tester);
        await iSee(tester, '2 episodes · 2.0 GB');
        await iTap(tester, 'Download what is missing');
        await isBeingDownloaded(tester, 'Episode 2');
        await theDownloadButtonSays(tester, 'In queue · 1 of 3');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Only what is missing''',
          success,
        );
      }
    });
    testWidgets('''Only the unwatched''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Only the unwatched''');
        await bddSetUp(tester);
        await isWatched(tester, 'Episode 1');
        await iOpenThePageOf(tester, 'Test Show');
        await iTapTheDownloadButton(tester);
        await iTap(tester, 'Download only the unwatched');
        await isBeingDownloaded(tester, 'Episode 2');
        await isBeingDownloaded(tester, 'Episode 3');
        await isNotBeingDownloaded(tester, 'Episode 1');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Only the unwatched''',
          success,
        );
      }
    });
    testWidgets('''What does not fit is not started''', (tester) async {
      var success = true;
      try {
        await beforeEach('''What does not fit is not started''');
        await bddSetUp(tester);
        await theDeviceHasGbFree(tester, 2);
        await iOpenThePageOf(tester, 'Test Show');
        await iTapTheDownloadButton(tester);
        await iTap(tester, 'Download all');
        await aMessageSaysThereIsNoRoom(tester);
        await theDownloadButtonSays(tester, 'Download');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''What does not fit is not started''',
          success,
        );
      }
    });
    testWidgets('''Cancelled, what is here stays''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Cancelled, what is here stays''');
        await bddSetUp(tester);
        await isDownloaded(tester, 'Episode 1');
        await isOnItsWay(tester, 'Episode 2');
        await iOpenThePageOf(tester, 'Test Show');
        await iTapTheDownloadButton(tester);
        await iTap(tester, 'Cancel what is on its way');
        await theDownloadButtonSays(tester, '1 downloaded');
        await isStillOnTheDevice(tester, 'Episode 1');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Cancelled, what is here stays''',
          success,
        );
      }
    });
    testWidgets('''Removed from the device, once I am sure''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Removed from the device, once I am sure''');
        await bddSetUp(tester);
        await isDownloaded(tester, 'Episode 1');
        await isDownloaded(tester, 'Episode 2');
        await iOpenThePageOf(tester, 'Test Show');
        await iTapTheDownloadButton(tester);
        await iTap(tester, 'Remove from this device');
        await iSee(tester, '2 episodes · 2.0 GB. They stay on the server.');
        await iConfirmTheRemoval(tester);
        await nothingIsKeptOnTheDevice(tester);
        await theDownloadButtonSays(tester, 'Download');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Removed from the device, once I am sure''',
          success,
        );
      }
    });
    testWidgets('''Without a connection, only what is here can be removed''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Without a connection, only what is here can be removed''');
        await bddSetUp(tester);
        await isDownloaded(tester, 'Episode 1');
        await iOpenThePageOf(tester, 'Test Show');
        await theServerIsAway(tester);
        await iTapTheDownloadButton(tester);
        await iSee(tester, 'Remove from this device');
        await iDoNotSee(tester, 'Download what is missing');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Without a connection, only what is here can be removed''',
          success,
        );
      }
    });
    testWidgets('''An album is downloaded''', (tester) async {
      var success = true;
      try {
        await beforeEach('''An album is downloaded''');
        await bddSetUp(tester);
        await theServerLetsMeDownloadTheSongs(tester);
        await iOpenThePageOf(tester, 'Test Album');
        await iTapTheDownloadButton(tester);
        await iSee(tester, '2 songs · 8 MB');
        await iTap(tester, 'Download all');
        await isBeingDownloaded(tester, 'Track 1');
        await isBeingDownloaded(tester, 'Track 2');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''An album is downloaded''',
          success,
        );
      }
    });
    testWidgets('''A series of books is downloaded from its folder''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''A series of books is downloaded from its folder''');
        await bddSetUp(tester);
        await theServerLetsMeDownloadTheBooksOfTheSeries(tester);
        await iOpenTheSeriesOfBooks(tester);
        await iTapTheDownloadButton(tester);
        await iSee(tester, '3 volumes');
        await iTap(tester, 'Download all');
        await isBeingDownloaded(tester, 'Test Series Vol. 2');
        await iOpenDownloads(tester);
        await iSee(tester, 'Test Series');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A series of books is downloaded from its folder''',
          success,
        );
      }
    });
    testWidgets('''On a phone, an album is downloaded from its card''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''On a phone, an album is downloaded from its card''');
        await bddSetUp(tester);
        await theAppRunsOnA(tester, 'phone');
        await theServerLetsMeDownloadTheSongs(tester);
        await iOpenTheLibrary(tester, 'Music');
        await iLongpress(tester, 'Test Album');
        await iTap(tester, 'Download');
        await iTap(tester, 'Download all');
        await isBeingDownloaded(tester, 'Track 1');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''On a phone, an album is downloaded from its card''',
          success,
        );
      }
    });
    testWidgets('''Downloads shows a series as one line, which opens''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Downloads shows a series as one line, which opens''');
        await bddSetUp(tester);
        await isDownloaded(tester, 'Episode 1');
        await isDownloaded(tester, 'Episode 2');
        await iOpenDownloads(tester);
        await iSee(tester, 'Test Show');
        await iSee(tester, '2 episodes · 2.0 GB');
        await iDoNotSee(tester, 'Episode 2');
        await iTap(tester, 'Test Show');
        await iSee(tester, 'Episode 2');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Downloads shows a series as one line, which opens''',
          success,
        );
      }
    });
    testWidgets('''A whole series is paused, and goes on''', (tester) async {
      var success = true;
      try {
        await beforeEach('''A whole series is paused, and goes on''');
        await bddSetUp(tester);
        await isOnItsWay(tester, 'Episode 1');
        await isOnItsWay(tester, 'Episode 2');
        await iOpenDownloads(tester);
        await iSee(tester, 'In queue · 0 of 2 · 2.0 GB');
        await iTapTheButton(tester, 'Pause');
        await nothingIsBeingDownloaded(tester);
        await iSee(tester, 'Paused · 0 of 2 · 2.0 GB');
        await iTapTheButton(tester, 'Resume');
        await isBeingDownloaded(tester, 'Episode 1');
        await isBeingDownloaded(tester, 'Episode 2');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A whole series is paused, and goes on''',
          success,
        );
      }
    });
    testWidgets('''A user who may not download has no button''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''A user who may not download has no button''');
        await bddSetUp(tester);
        await theServerDoesNotLetMeDownload(tester);
        await iOpenThePageOf(tester, 'Test Show');
        await thereIsNoDownloadButton(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A user who may not download has no button''',
          success,
        );
      }
    });
  });
}
