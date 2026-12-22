// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import './hook/hooks.dart';
import './step/the_app_is_signed_in.dart';
import './step/the_reader_shows_one_page_at_a_time.dart';
import './step/i_read_past_its_cover.dart';
import './step/i_hold_the_word.dart';
import './step/i_see.dart';
import './step/i_highlight_it.dart';
import './step/i_do_not_see.dart';
import './step/is_highlighted.dart';
import './step/i_close_the_book.dart';
import './step/i_read_it_again.dart';
import './step/i_open_the_notes.dart';
import './step/i_drag_the_mouse_from_to.dart';
import './step/the_reader_shows.dart';
import './step/i_copy_it.dart';
import './step/the_clipboard_holds.dart';
import './step/has_no_highlights.dart';
import './step/i_tap.dart';
import './step/i_write_the_note.dart';
import './step/has_the_note.dart';
import './step/i_tap_the_word.dart';
import './step/i_press.dart';
import './step/the_book_is_still_open.dart';
import './step/i_tap_the_button.dart';
import './step/i_see_a_line.dart';
import './step/another_device_highlights.dart';
import './step/the_server_has_no_lighthouse_plugin.dart';
import './step/i_open_the_contents.dart';
import './step/the_server_just_got_the_lighthouse_plugin.dart';
import './step/the_server_has_lost_the_lighthouse_plugin.dart';
import './step/the_server_is_away_after_the_lighthouse_plugin_was_found.dart';
import './step/i_read.dart';
import './step/the_app_runs_on_a.dart';
import './step/the_device_has_no_microphone.dart';
import './step/i_wait_seconds.dart';
import './step/i_save_the_recording.dart';
import './step/has_a_voice_note_of_seconds.dart';
import './step/the_file_of_is_kept.dart';
import './step/the_voice_note_plays.dart';
import './step/no_voice_note_plays.dart';
import './step/has_no_voice_note.dart';
import './step/the_file_of_is_deleted.dart';
import './step/the_microphone_cannot_be_used.dart';
import './step/i_tap_the_voice_button_of.dart';
import './step/i_send_the_quote_card.dart';
import './step/a_quote_card_of_was_sent.dart';
import './step/the_file_manager_opens.dart';
import './step/i_copy_the_quotes_text.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''Highlights and notes''', () {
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

    testWidgets(
        '''A word held is selected; a colour highlights it, kept for next time''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A word held is selected; a colour highlights it, kept for next time''');
        await bddSetUp(tester);
        await iReadPastItsCover(tester, 'book-epub');
        await iHoldTheWord(tester, 'first');
        await iSee(tester, 'Add note');
        await iHighlightIt(tester, 'red');
        await iDoNotSee(tester, 'Add note');
        await isHighlighted(tester, 'first', 'red');
        await iCloseTheBook(tester);
        await iReadItAgain(tester);
        await iOpenTheNotes(tester);
        await iSee(tester, 'first');
        await iSee(tester, 'Page 2');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A word held is selected; a colour highlights it, kept for next time''',
          success,
        );
      }
    });
    testWidgets(
        '''A mouse dragged over text selects it, without turning the page''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A mouse dragged over text selects it, without turning the page''');
        await bddSetUp(tester);
        await iReadPastItsCover(tester, 'book-epub');
        await iDragTheMouseFromTo(tester, 'first', 'novel');
        await iSee(tester, 'Copy');
        await theReaderShows(tester, 'Page 2 of 4');
        await iCopyIt(tester);
        await theClipboardHolds(tester, 'first chapter of the test novel');
        await iSee(tester, 'Text copied');
        await hasNoHighlights(tester, 'book-epub');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A mouse dragged over text selects it, without turning the page''',
          success,
        );
      }
    });
    testWidgets('''A note highlights the passage in yellow''', (tester) async {
      var success = true;
      try {
        await beforeEach('''A note highlights the passage in yellow''');
        await bddSetUp(tester);
        await iReadPastItsCover(tester, 'book-epub');
        await iHoldTheWord(tester, 'test');
        await iTap(tester, 'Add note');
        await iWriteTheNote(tester, 'A good start');
        await isHighlighted(tester, 'test', 'yellow');
        await hasTheNote(tester, 'test', 'A good start');
        await iOpenTheNotes(tester);
        await iSee(tester, 'A good start');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A note highlights the passage in yellow''',
          success,
        );
      }
    });
    testWidgets('''A tap on a highlight changes its colour, or removes it''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A tap on a highlight changes its colour, or removes it''');
        await bddSetUp(tester);
        await iReadPastItsCover(tester, 'book-epub');
        await iHoldTheWord(tester, 'first');
        await iHighlightIt(tester, 'yellow');
        await iTapTheWord(tester, 'first');
        await iSee(tester, 'Remove highlight');
        await iHighlightIt(tester, 'blue');
        await isHighlighted(tester, 'first', 'blue');
        await iTapTheWord(tester, 'first');
        await iTap(tester, 'Remove highlight');
        await hasNoHighlights(tester, 'book-epub');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A tap on a highlight changes its colour, or removes it''',
          success,
        );
      }
    });
    testWidgets('''Esc closes the menu, and the selection goes with it''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Esc closes the menu, and the selection goes with it''');
        await bddSetUp(tester);
        await iReadPastItsCover(tester, 'book-epub');
        await iHoldTheWord(tester, 'first');
        await iPress(tester, 'Esc');
        await iDoNotSee(tester, 'Add note');
        await theBookIsStillOpen(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Esc closes the menu, and the selection goes with it''',
          success,
        );
      }
    });
    testWidgets('''A highlight removed from the notes is gone from the page''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A highlight removed from the notes is gone from the page''');
        await bddSetUp(tester);
        await iReadPastItsCover(tester, 'book-epub');
        await iHoldTheWord(tester, 'first');
        await iHighlightIt(tester, 'red');
        await iOpenTheNotes(tester);
        await iTapTheButton(tester, 'Remove highlight');
        await iSeeALine(tester, 'No highlights yet');
        await hasNoHighlights(tester, 'book-epub');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A highlight removed from the notes is gone from the page''',
          success,
        );
      }
    });
    testWidgets(
        '''A highlight made on another device shows when the book opens''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A highlight made on another device shows when the book opens''');
        await bddSetUp(tester);
        await iReadPastItsCover(tester, 'book-epub');
        await anotherDeviceHighlights(tester, 'first', 'blue');
        await iCloseTheBook(tester);
        await iReadItAgain(tester);
        await iOpenTheNotes(tester);
        await iSee(tester, 'first');
        await isHighlighted(tester, 'first', 'blue');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A highlight made on another device shows when the book opens''',
          success,
        );
      }
    });
    testWidgets(
        '''Without the Lighthouse plugin, selected text can only be copied''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''Without the Lighthouse plugin, selected text can only be copied''');
        await bddSetUp(tester);
        await theServerHasNoLighthousePlugin(tester);
        await iReadPastItsCover(tester, 'book-epub');
        await iHoldTheWord(tester, 'first');
        await iSee(tester, 'Copy');
        await iSee(tester, 'Share…');
        await iDoNotSee(tester, 'Add note');
        await iDoNotSee(tester, 'Remove highlight');
        await iPress(tester, 'Esc');
        await iOpenTheContents(tester);
        await iDoNotSee(tester, 'Notes');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Without the Lighthouse plugin, selected text can only be copied''',
          success,
        );
      }
    });
    testWidgets('''A plugin found when the book opens brings the highlights''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A plugin found when the book opens brings the highlights''');
        await bddSetUp(tester);
        await theServerJustGotTheLighthousePlugin(tester);
        await iReadPastItsCover(tester, 'book-epub');
        await iHoldTheWord(tester, 'first');
        await iHighlightIt(tester, 'red');
        await isHighlighted(tester, 'first', 'red');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A plugin found when the book opens brings the highlights''',
          success,
        );
      }
    });
    testWidgets('''A plugin no longer there takes the highlights away''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A plugin no longer there takes the highlights away''');
        await bddSetUp(tester);
        await theServerHasLostTheLighthousePlugin(tester);
        await iReadPastItsCover(tester, 'book-epub');
        await iHoldTheWord(tester, 'first');
        await iSee(tester, 'Copy');
        await iDoNotSee(tester, 'Add note');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A plugin no longer there takes the highlights away''',
          success,
        );
      }
    });
    testWidgets(
        '''With the server away, a plugin found before still keeps the notes''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''With the server away, a plugin found before still keeps the notes''');
        await bddSetUp(tester);
        await theServerIsAwayAfterTheLighthousePluginWasFound(tester);
        await iReadPastItsCover(tester, 'book-epub');
        await iHoldTheWord(tester, 'test');
        await iTap(tester, 'Add note');
        await iWriteTheNote(tester, 'Read offline');
        await hasTheNote(tester, 'test', 'Read offline');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''With the server away, a plugin found before still keeps the notes''',
          success,
        );
      }
    });
    testWidgets('''A comic's pages have no text to select, so no notes''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A comic's pages have no text to select, so no notes''');
        await bddSetUp(tester);
        await iRead(tester, 'book-comic');
        await iOpenTheContents(tester);
        await iDoNotSee(tester, 'Notes');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A comic's pages have no text to select, so no notes''',
          success,
        );
      }
    });
    testWidgets('''Without a microphone, no voice note is offered''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''Without a microphone, no voice note is offered''');
        await bddSetUp(tester);
        await theAppRunsOnA(tester, 'phone');
        await theDeviceHasNoMicrophone(tester);
        await iReadPastItsCover(tester, 'book-epub');
        await iHoldTheWord(tester, 'first');
        await iSee(tester, 'Add note');
        await iDoNotSee(tester, 'Record voice note');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Without a microphone, no voice note is offered''',
          success,
        );
      }
    });
    testWidgets('''A voice note is recorded on a selection, and played''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A voice note is recorded on a selection, and played''');
        await bddSetUp(tester);
        await iReadPastItsCover(tester, 'book-epub');
        await iHoldTheWord(tester, 'first');
        await iTap(tester, 'Record voice note');
        await iSee(tester, 'Recording…');
        await iWaitSeconds(tester, 3);
        await iSee(tester, '0:03');
        await iSaveTheRecording(tester);
        await isHighlighted(tester, 'first', 'yellow');
        await hasAVoiceNoteOfSeconds(tester, 'first', 7);
        await theFileOfIsKept(tester, 'voice-1.wav');
        await iTapTheWord(tester, 'first');
        await iSee(tester, 'Voice note · 0:07');
        await iTapTheButton(tester, 'Play voice note');
        await theVoiceNotePlays(tester, 'voice-1.wav');
        await iTapTheButton(tester, 'Stop voice note');
        await noVoiceNotePlays(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A voice note is recorded on a selection, and played''',
          success,
        );
      }
    });
    testWidgets(
        '''A voice note deleted is gone, file and all; the highlight stays''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A voice note deleted is gone, file and all; the highlight stays''');
        await bddSetUp(tester);
        await iReadPastItsCover(tester, 'book-epub');
        await iHoldTheWord(tester, 'first');
        await iHighlightIt(tester, 'red');
        await iTapTheWord(tester, 'first');
        await iTap(tester, 'Record voice note');
        await iSaveTheRecording(tester);
        await iTapTheWord(tester, 'first');
        await iTapTheButton(tester, 'Delete voice note');
        await hasNoVoiceNote(tester, 'first');
        await isHighlighted(tester, 'first', 'red');
        await theFileOfIsDeleted(tester, 'voice-1.wav');
        await iSee(tester, 'Record voice note');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A voice note deleted is gone, file and all; the highlight stays''',
          success,
        );
      }
    });
    testWidgets('''A recording cancelled leaves nothing''', (tester) async {
      var success = true;
      try {
        await beforeEach('''A recording cancelled leaves nothing''');
        await bddSetUp(tester);
        await iReadPastItsCover(tester, 'book-epub');
        await iHoldTheWord(tester, 'first');
        await iTap(tester, 'Record voice note');
        await iTap(tester, 'Cancel');
        await hasNoHighlights(tester, 'book-epub');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A recording cancelled leaves nothing''',
          success,
        );
      }
    });
    testWidgets('''Without a microphone, the reader says so''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Without a microphone, the reader says so''');
        await bddSetUp(tester);
        await theMicrophoneCannotBeUsed(tester);
        await iReadPastItsCover(tester, 'book-epub');
        await iHoldTheWord(tester, 'first');
        await iTap(tester, 'Record voice note');
        await iSeeALine(tester, 'Could not record');
        await hasNoHighlights(tester, 'book-epub');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Without a microphone, the reader says so''',
          success,
        );
      }
    });
    testWidgets(
        '''The notes play their voice notes; a highlight removed takes its voice note along''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''The notes play their voice notes; a highlight removed takes its voice note along''');
        await bddSetUp(tester);
        await iReadPastItsCover(tester, 'book-epub');
        await iHoldTheWord(tester, 'first');
        await iTap(tester, 'Record voice note');
        await iSaveTheRecording(tester);
        await iOpenTheNotes(tester);
        await iSee(tester, 'Voice note · 0:07');
        await iTapTheButton(tester, 'Play voice note');
        await theVoiceNotePlays(tester, 'voice-1.wav');
        await iTapTheButton(tester, 'Remove highlight');
        await hasNoHighlights(tester, 'book-epub');
        await noVoiceNotePlays(tester);
        await theFileOfIsDeleted(tester, 'voice-1.wav');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''The notes play their voice notes; a highlight removed takes its voice note along''',
          success,
        );
      }
    });
    testWidgets(
        '''A voice note has a play button on the page, which plays and stops it''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A voice note has a play button on the page, which plays and stops it''');
        await bddSetUp(tester);
        await iReadPastItsCover(tester, 'book-epub');
        await iHoldTheWord(tester, 'first');
        await iTap(tester, 'Record voice note');
        await iSaveTheRecording(tester);
        await iTapTheVoiceButtonOf(tester, 'first');
        await theVoiceNotePlays(tester, 'voice-1.wav');
        await iDoNotSee(tester, 'Copy');
        await iTapTheVoiceButtonOf(tester, 'first');
        await noVoiceNotePlays(tester);
        await iDoNotSee(tester, 'Copy');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A voice note has a play button on the page, which plays and stops it''',
          success,
        );
      }
    });
    testWidgets('''A highlight without a voice note has no play button''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A highlight without a voice note has no play button''');
        await bddSetUp(tester);
        await iReadPastItsCover(tester, 'book-epub');
        await iHoldTheWord(tester, 'first');
        await iHighlightIt(tester, 'red');
        await iTapTheVoiceButtonOf(tester, 'first');
        await noVoiceNotePlays(tester);
        await iDoNotSee(tester, 'Remove highlight');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A highlight without a voice note has no play button''',
          success,
        );
      }
    });
    testWidgets('''A voice note deleted takes its play button with it''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A voice note deleted takes its play button with it''');
        await bddSetUp(tester);
        await iReadPastItsCover(tester, 'book-epub');
        await iHoldTheWord(tester, 'first');
        await iTap(tester, 'Record voice note');
        await iSaveTheRecording(tester);
        await iTapTheWord(tester, 'first');
        await iTapTheButton(tester, 'Delete voice note');
        await iPress(tester, 'Esc');
        await iTapTheVoiceButtonOf(tester, 'first');
        await noVoiceNotePlays(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A voice note deleted takes its play button with it''',
          success,
        );
      }
    });
    testWidgets(
        '''A passage becomes a quote card, saved in the pictures folder on Linux''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A passage becomes a quote card, saved in the pictures folder on Linux''');
        await bddSetUp(tester);
        await iReadPastItsCover(tester, 'book-epub');
        await iHoldTheWord(tester, 'first');
        await iTap(tester, 'Share…');
        await iSee(tester, 'Share passage');
        await iTap(tester, 'Night');
        await iTap(tester, 'Story');
        await iSendTheQuoteCard(tester);
        await aQuoteCardOfWasSent(tester, 'story', 'first');
        await iSee(tester, 'Image saved in /home/reader/Pictures/Lighthouse');
        await iTap(tester, 'Open folder');
        await theFileManagerOpens(tester, '/home/reader/Pictures/Lighthouse');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A passage becomes a quote card, saved in the pictures folder on Linux''',
          success,
        );
      }
    });
    testWidgets(
        '''A highlight's note goes on its quote card, unless left out''',
        (tester) async {
      var success = true;
      try {
        await beforeEach(
            '''A highlight's note goes on its quote card, unless left out''');
        await bddSetUp(tester);
        await iReadPastItsCover(tester, 'book-epub');
        await iHoldTheWord(tester, 'test');
        await iTap(tester, 'Add note');
        await iWriteTheNote(tester, 'A good start');
        await iTapTheWord(tester, 'test');
        await iTap(tester, 'Share…');
        await iSee(tester, 'A good start');
        await iTap(tester, 'Include my note');
        await iDoNotSee(tester, 'A good start');
        await iCopyTheQuotesText(tester);
        await theClipboardHolds(tester, '“test”\n— Test Novel');
        await iSee(tester, 'Text copied');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''A highlight's note goes on its quote card, unless left out''',
          success,
        );
      }
    });
  });
}
