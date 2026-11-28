// The web build's reader in Chrome against the test server: the books
// come into memory and stay in the browser's IndexedDB (no files there).
// Run by tool/web_test.sh; see web_playback_test.dart.
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:jellyfin_test_server/jellyfin_test_server.dart';
import 'package:lighthouse/core/browser.dart';
import 'package:lighthouse/features/reader/data/book_repository.dart';

import 'features/step/i_am_signed_in_as_a_new_user.dart';
import 'features/step/i_close_the_book.dart';
import 'features/step/i_read_from.dart';
import 'features/step/i_read_it_again.dart';
import 'features/step/i_turn_the_page_with_a_swipe.dart';
import 'features/step/i_turn_the_page_with_the_right_arrow_key.dart';
import 'features/step/the_reader_shows.dart';
import 'features/step/the_server_keeps_page_of.dart';
import 'features/step/world.dart' as world;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async => world.server = await TestServer.start());

  testWidgets('a comic: its pages turn, and its place is kept', (tester) async {
    await signInAsANewUser(tester);
    await iReadFrom(tester, Fixtures.testComic, 'Books');
    await theReaderShows(tester, 'Page 1 of 5');
    // The page curl, a shader in the browser too.
    await iTurnThePageWithASwipe(tester);
    await iTurnThePageWithTheRightArrowKey(tester);
    await theReaderShows(tester, 'Page 3 of 5');
    await iCloseTheBook(tester);
    await theServerKeepsPageOf(tester, 3, Fixtures.testComic);
    await iReadItAgain(tester);
    await theReaderShows(tester, 'Page 3 of 5');
  });

  testWidgets('a PDF: PDFium in WebAssembly', (tester) async {
    await signInAsANewUser(tester);
    await iReadFrom(tester, Fixtures.testBook, 'Books');
    await theReaderShows(tester, 'Page 1 of ${Fixtures.bookPages}');
    await iTurnThePageWithTheRightArrowKey(tester);
    await theReaderShows(tester, 'Page 2 of ${Fixtures.bookPages}');
  });

  testWidgets('an EPUB: laid out in the browser', (tester) async {
    await signInAsANewUser(tester);
    await iReadFrom(tester, Fixtures.testNovel, 'Books');
    await theReaderShows(tester, 'Page 1 of 3');
    await iTurnThePageWithTheRightArrowKey(tester);
    await theReaderShows(tester, 'Page 2 of 3');
  });

  testWidgets("a book read is kept in the browser's IndexedDB", (tester) async {
    await signInAsANewUser(tester);
    await iReadFrom(tester, Fixtures.testComic, 'Books');
    await theReaderShows(tester, 'Page 1 of 5');
    await iCloseTheBook(tester);
    final item = await world.server.findItem(
      world.user,
      Fixtures.testComic,
      type: 'Book',
    );
    final kept = await browserBlobs('books')
        .read(bookCacheKey(item['ServerId'] as String, item['Id'] as String));
    // A CBZ: a zip, whole.
    expect(kept, isNotNull);
    expect(kept!.take(2), [0x50, 0x4B]);
  });
}
