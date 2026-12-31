// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import './hook/hooks.dart';
import './step/the_app_is_signed_in.dart';
import './step/the_server_lets_me_download_of_gb.dart';
import './step/i_open_the_page_of.dart';
import './step/the_download_button_says.dart';
import './step/i_tap_the_download_button.dart';
import './step/percent_of_has_come.dart';
import './step/all_of_has_come.dart';
import './step/is_on_its_way.dart';
import './step/i_tap.dart';
import './step/nothing_is_being_downloaded.dart';
import './step/is_being_downloaded.dart';
import './step/is_downloaded.dart';
import './step/nothing_is_kept_on_the_device.dart';
import './step/there_is_no_download_button.dart';
import './step/the_server_does_not_let_me_download.dart';
import './step/i_open_downloads.dart';
import './step/i_see.dart';
import './step/the_device_has_gb_free.dart';
import './step/a_message_says_there_is_no_room.dart';
import './step/the_server_refuses.dart';
import './step/i_tap_the_button.dart';
import './step/i_open_the_app_again_with_nothing_under_way.dart';
import './step/i_remove_all_downloads.dart';
import './step/i_play_it.dart';
import './step/plays_from_the_device.dart';
import './step/the_player_offers_no_quality.dart';
import './step/the_app_runs_on_a.dart';
import './step/i_open_the_library.dart';
import './step/i_longpress.dart';
import './step/there_is_no_wifi_for.dart';
import './step/downloads_use_wifi_only.dart';
import './step/i_open_settings.dart';
import './step/downloads_use_any_network.dart';
import './step/the_wifi_switch_is_there.dart';
import './step/i_sign_out.dart';
import './step/i_am_signed_out.dart';
import './step/is_still_on_the_device.dart';
import './step/i_am_still_signed_in.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''Downloads''', () {
    Future<void> bddSetUp(WidgetTester tester) async {
      await theAppIsSignedIn(tester);
      await theServerLetsMeDownloadOfGb(tester, 'Test Movie', 2);
    }

    Future<void> beforeEach(String title, [List<String>? tags]) async {
      await Hooks.beforeEach(title, tags);
    }

    Future<void> afterEach(String title, bool success,
        [List<String>? tags]) async {
      await Hooks.afterEach(title, success, tags);
    }

    testWidgets('''A movie is downloaded from its page''', (tester) async {
      var success = true;
      try {
        await beforeEach('''A movie is downloaded from its page''');
        await bddSetUp(tester);
        await iOpenThePageOf(tester, 'Test Movie');
        await theDownloadButtonSays(tester, 'Download · 2.0 GB');
        await iTapTheDownloadButton(tester);
        await theDownloadButtonSays(tester, 'In queue');
        await percentOfHasCome(tester, 50, 'Test Movie');
        await theDownloadButtonSays(tester, 'Downloading · 50%');
        await allOfHasCome(tester, 'Test Movie');
        await theDownloadButtonSays(tester, 'Downloaded');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A movie is downloaded from its page''',
          success,
        );
      }
    });
    testWidgets('''Stopped, a download goes on when I say''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Stopped, a download goes on when I say''');
        await bddSetUp(tester);
        await isOnItsWay(tester, 'Test Movie');
        await iOpenThePageOf(tester, 'Test Movie');
        await iTapTheDownloadButton(tester);
        await iTap(tester, 'Pause');
        await theDownloadButtonSays(tester, 'Paused');
        await nothingIsBeingDownloaded(tester);
        await iTapTheDownloadButton(tester);
        await iTap(tester, 'Resume');
        await theDownloadButtonSays(tester, 'In queue');
        await isBeingDownloaded(tester, 'Test Movie');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Stopped, a download goes on when I say''',
          success,
        );
      }
    });
    testWidgets('''A download is removed from the device''', (tester) async {
      var success = true;
      try {
        await beforeEach('''A download is removed from the device''');
        await bddSetUp(tester);
        await isDownloaded(tester, 'Test Movie');
        await iOpenThePageOf(tester, 'Test Movie');
        await iTapTheDownloadButton(tester);
        await iTap(tester, 'Remove from this device');
        await theDownloadButtonSays(tester, 'Download · 2.0 GB');
        await nothingIsKeptOnTheDevice(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A download is removed from the device''',
          success,
        );
      }
    });
    testWidgets('''What the server does not give has no button''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''What the server does not give has no button''');
        await bddSetUp(tester);
        await iOpenThePageOf(tester, 'HEVC Movie');
        await thereIsNoDownloadButton(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''What the server does not give has no button''',
          success,
        );
      }
    });
    testWidgets('''A user who may not download is told so''', (tester) async {
      var success = true;
      try {
        await beforeEach('''A user who may not download is told so''');
        await bddSetUp(tester);
        await theServerDoesNotLetMeDownload(tester);
        await iOpenDownloads(tester);
        await iSee(tester,
            'The server does not let this user download. Whoever runs it can allow it in the user’s settings.');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A user who may not download is told so''',
          success,
        );
      }
    });
    testWidgets('''What does not fit is not started''', (tester) async {
      var success = true;
      try {
        await beforeEach('''What does not fit is not started''');
        await bddSetUp(tester);
        await theDeviceHasGbFree(tester, 1);
        await iOpenThePageOf(tester, 'Test Movie');
        await iTapTheDownloadButton(tester);
        await aMessageSaysThereIsNoRoom(tester);
        await theDownloadButtonSays(tester, 'Download · 2.0 GB');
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
    testWidgets('''A download that fails says why, and is tried again''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A download that fails says why, and is tried again''');
        await bddSetUp(tester);
        await isOnItsWay(tester, 'Test Movie');
        await iOpenDownloads(tester);
        await theServerRefuses(tester, 'Test Movie');
        await iSee(tester, 'The server does not let you download this.');
        await iTapTheButton(tester, 'Retry');
        await isBeingDownloaded(tester, 'Test Movie');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A download that fails says why, and is tried again''',
          success,
        );
      }
    });
    testWidgets('''Closing the app does not lose what was on its way''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Closing the app does not lose what was on its way''');
        await bddSetUp(tester);
        await isOnItsWay(tester, 'Test Movie');
        await iOpenTheAppAgainWithNothingUnderWay(tester);
        await isBeingDownloaded(tester, 'Test Movie');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Closing the app does not lose what was on its way''',
          success,
        );
      }
    });
    testWidgets('''Downloads shows what is on its way and what is here''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Downloads shows what is on its way and what is here''');
        await bddSetUp(tester);
        await theServerLetsMeDownloadOfGb(tester, 'HEVC Movie', 1);
        await isDownloaded(tester, 'Test Movie');
        await isOnItsWay(tester, 'HEVC Movie');
        await iOpenDownloads(tester);
        await iSee(tester, 'In progress');
        await iSee(tester, 'HEVC Movie');
        await iSee(tester, 'Movies');
        await iSee(tester, 'Test Movie');
        await iSee(tester, '2.0 GB used · 100.0 GB free');
        await iRemoveAllDownloads(tester);
        await nothingIsKeptOnTheDevice(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Downloads shows what is on its way and what is here''',
          success,
        );
      }
    });
    testWidgets('''A downloaded movie plays from the device''', (tester) async {
      var success = true;
      try {
        await beforeEach('''A downloaded movie plays from the device''');
        await bddSetUp(tester);
        await isDownloaded(tester, 'Test Movie');
        await iOpenThePageOf(tester, 'Test Movie');
        await iPlayIt(tester);
        await playsFromTheDevice(tester, 'Test Movie');
        await thePlayerOffersNoQuality(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A downloaded movie plays from the device''',
          success,
        );
      }
    });
    testWidgets('''On a phone, a card's actions download it''', (tester) async {
      var success = true;
      try {
        await beforeEach('''On a phone, a card's actions download it''');
        await bddSetUp(tester);
        await theAppRunsOnA(tester, 'phone');
        await iOpenTheLibrary(tester, 'Movies');
        await iLongpress(tester, 'Test Movie');
        await iTap(tester, 'Download · 2.0 GB');
        await isBeingDownloaded(tester, 'Test Movie');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''On a phone, a card's actions download it''',
          success,
        );
      }
    });
    testWidgets('''On a phone, downloads wait for Wi-Fi''', (tester) async {
      var success = true;
      try {
        await beforeEach('''On a phone, downloads wait for Wi-Fi''');
        await bddSetUp(tester);
        await theAppRunsOnA(tester, 'phone');
        await iOpenThePageOf(tester, 'Test Movie');
        await iTapTheDownloadButton(tester);
        await thereIsNoWifiFor(tester, 'Test Movie');
        await theDownloadButtonSays(tester, 'Waiting for Wi-Fi');
        await downloadsUseWifiOnly(tester);
        await iOpenSettings(tester);
        await iTap(tester, 'Download only over Wi-Fi');
        await downloadsUseAnyNetwork(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''On a phone, downloads wait for Wi-Fi''',
          success,
        );
      }
    });
    testWidgets('''Only a phone asks about Wi-Fi ('phone', true)''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''Only a phone asks about Wi-Fi ('phone', true)''');
        await bddSetUp(tester);
        await theAppRunsOnA(tester, 'phone');
        await iOpenSettings(tester);
        await theWifiSwitchIsThere(tester, true);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Only a phone asks about Wi-Fi ('phone', true)''',
          success,
        );
      }
    });
    testWidgets('''Only a phone asks about Wi-Fi ('TV', false)''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''Only a phone asks about Wi-Fi ('TV', false)''');
        await bddSetUp(tester);
        await theAppRunsOnA(tester, 'TV');
        await iOpenSettings(tester);
        await theWifiSwitchIsThere(tester, false);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Only a phone asks about Wi-Fi ('TV', false)''',
          success,
        );
      }
    });
    testWidgets('''Signing out can keep the downloads''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Signing out can keep the downloads''');
        await bddSetUp(tester);
        await isDownloaded(tester, 'Test Movie');
        await iSignOut(tester);
        await iTap(tester, 'Sign out and keep');
        await iAmSignedOut(tester);
        await isStillOnTheDevice(tester, 'Test Movie');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Signing out can keep the downloads''',
          success,
        );
      }
    });
    testWidgets('''Signing out can remove the downloads''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Signing out can remove the downloads''');
        await bddSetUp(tester);
        await isDownloaded(tester, 'Test Movie');
        await iSignOut(tester);
        await iTap(tester, 'Sign out and remove');
        await iAmSignedOut(tester);
        await nothingIsKeptOnTheDevice(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Signing out can remove the downloads''',
          success,
        );
      }
    });
    testWidgets('''Signing out can be called off''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Signing out can be called off''');
        await bddSetUp(tester);
        await isDownloaded(tester, 'Test Movie');
        await iSignOut(tester);
        await iTap(tester, 'Cancel');
        await iAmStillSignedIn(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Signing out can be called off''',
          success,
        );
      }
    });
  });
}
