// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import './hook/hooks.dart';
import './step/the_app_is_signed_in.dart';
import './step/the_app_runs_on_a.dart';
import './step/i_read.dart';
import './step/i_press_on_the_remote.dart';
import './step/the_reader_shows.dart';
import './step/i_am_back_on_the_books_page.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''Reading on a TV''', () {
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

    testWidgets('''The arrows turn the pages, Back leaves the book''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''The arrows turn the pages, Back leaves the book''');
        await bddSetUp(tester);
        await iRead(tester, 'book-comic');
        await iPressOnTheRemote(tester, 'Right');
        await theReaderShows(tester, 'Page 2 of 5');
        await iPressOnTheRemote(tester, 'Left');
        await theReaderShows(tester, 'Page 1 of 5');
        await iPressOnTheRemote(tester, 'Back');
        await iAmBackOnTheBooksPage(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The arrows turn the pages, Back leaves the book''',
          success,
        );
      }
    });
  });
}
