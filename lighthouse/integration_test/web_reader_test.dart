// The web build's reader in Chrome against the test server: the books
// come into memory and stay in the browser's IndexedDB (no files there).
// Run by tool/web_test.sh; see web_playback_test.dart.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:jellyfin_test_server/jellyfin_test_server.dart';
import 'package:lighthouse/core/browser.dart';
import 'package:lighthouse/features/reader/application/reader_controller.dart';
import 'package:lighthouse/features/reader/data/book_document.dart';
import 'package:lighthouse/features/reader/data/book_repository.dart';
import 'package:lighthouse/features/reader/presentation/page_curl/page_curl_painter.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';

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
    await expectThePageCurls(tester);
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
    await expectThePageCurls(tester);
    await iTurnThePageWithTheRightArrowKey(tester);
    await theReaderShows(tester, 'Page 2 of ${Fixtures.bookPages}');
  });

  testWidgets('an EPUB: laid out in the browser', (tester) async {
    await signInAsANewUser(tester);
    await iReadFrom(tester, Fixtures.testNovel, 'Books');
    await theReaderShows(tester, 'Page 1 of 4');
    await expectTheCoverDrawn(tester);
    await expectThePageCurls(tester);
    await iTurnThePageWithTheRightArrowKey(tester);
    await theReaderShows(tester, 'Page 2 of 4');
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

/// A page lifted halfway is drawn by the shader, not the flat fold the
/// view falls back to when a page's picture fails (as a comic's did: the
/// browser has no ImageDescriptor size). Let go before the middle, it
/// falls back: the page stays.
Future<void> expectThePageCurls(WidgetTester tester) async {
  final sheet = tester.getRect(find.byKey(ReaderScreen.pages));
  final finger = await tester.startGesture(
    Offset(sheet.left + sheet.width * 0.85, sheet.center.dy),
  );
  final curl = find.byWidgetPredicate(
    (w) => w is CustomPaint && w.painter is PageCurlPainter,
  );
  // Past the drag's slop at once: a finger held still on an EPUB's text
  // is a long press, selecting it.
  await finger.moveBy(Offset(-sheet.width * 0.1, 0));
  await tester.pump();
  // The pictures of the pages come asynchronously.
  for (var i = 0; i < 50 && curl.evaluate().isEmpty; i++) {
    await finger.moveBy(Offset(-sheet.width * 0.005, 0));
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(curl, findsOneWidget);
  await finger.up();
  await tester.pump(const Duration(seconds: 1));
}

/// The first page, the EPUB's cover image, drawn: the browser cannot tell
/// an encoded image's size before decoding it (ImageDescriptor.width
/// throws), which once left every image of an EPUB blank there.
Future<void> expectTheCoverDrawn(WidgetTester tester) async {
  final reader = tester.widget<ReaderScreen>(find.byType(ReaderScreen));
  final session = ProviderScope.containerOf(
    tester.element(find.byType(ReaderScreen)),
  ).read(readerControllerProvider(reader.itemId)).value!;
  final page = await session.document.pageImage(
    0,
    const Size(100, 150),
    PageColors.plain,
  );
  final pixels = (await page.toByteData())!;
  page.dispose();
  var drawn = 0;
  for (var i = 3; i < pixels.lengthInBytes; i += 4) {
    if (pixels.getUint8(i) > 0) drawn++;
  }
  expect(drawn, greaterThan(0), reason: 'the cover image is drawn');
}
