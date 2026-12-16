// Books against the test server's fixture books (fixtures/media/books):
// download, the place kept on 12.4's scale (10000 ticks a page), "continue
// reading", read / unread, search.
@Tags(['server'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jellyfin_test_server/jellyfin_test_server.dart';
import 'package:lighthouse/api/client_info.dart';
import 'package:lighthouse/api/models/base_item_dto.dart';
import 'package:lighthouse/core/storage.dart';
import 'package:lighthouse/features/auth/data/auth_repository.dart';
import 'package:lighthouse/features/library/data/library_repository.dart';
import 'package:lighthouse/features/reader/data/book_format.dart';
import 'package:lighthouse/features/reader/data/book_repository.dart';
import 'package:lighthouse/features/reader/data/reading_position.dart';
import 'package:lighthouse/features/server/data/server_repository.dart';

void main() {
  late TestServer server;
  late JellyfinLibraryRepository library;
  late JellyfinBookRepository books;
  late Directory cache;
  const client = ClientInfo(deviceId: 'flutter-books-tests', device: 'tests');

  setUpAll(() async => server = await TestServer.start());
  setUp(() async {
    final user = await server.createUser();
    final info = await JellyfinServerRepository(() async => client)
        .probe(server.url);
    final session = await JellyfinAuthRepository(() async => client)
        .login(info, user.name, user.password);
    library = JellyfinLibraryRepository(
      session,
      () async => client,
      onUnauthorized: () {},
    );
    cache = await Directory.systemTemp.createTemp('jf-books-');
    addTearDown(() => cache.delete(recursive: true));
    books = JellyfinBookRepository(
      session,
      () async => client,
      () async => cache,
      MemoryKeyValueStore(),
      onUnauthorized: () {},
    );
  });

  /// What [parent]'s grid lists, by name.
  Future<Map<String, BaseItemDto>> children(BaseItemDto parent) async {
    final page = await library.children(parent, startIndex: 0, limit: 50);
    return {for (final b in page.items) b.name: b};
  }

  Future<BaseItemDto> booksView() async =>
      (await library.views()).firstWhere((v) => v.collectionType == 'books');

  /// The books, in their author's folder.
  Future<Map<String, BaseItemDto>> all() async =>
      children((await children(await booksView()))[Fixtures.testAuthor]!);

  test('the Books library lists its folders, as on disk', () async {
    final top = await children(await booksView());
    expect(top.keys, [Fixtures.testAuthor]);
    expect(top[Fixtures.testAuthor]!.type, BaseItemKind.folder);
  });

  test("a folder's first two books and how many, for its card", () async {
    final author = (await children(await booksView()))[Fixtures.testAuthor]!;
    final books = await library.folderBooks(author.id);
    expect(books.totalRecordCount, Fixtures.bookCount);
    expect(books.items.map((b) => b.name), [
      Fixtures.testBook,
      Fixtures.testComic,
    ]);
    // The library holds folders, no books right inside: not a series.
    final top = await library.folderBooks((await booksView()).id);
    expect(top.totalRecordCount, 0);
  });

  test('the next book: the one after it in its folder, by name', () async {
    final found = await all();
    final afterBook = await library.nextInSeries(found[Fixtures.testBook]!.id);
    expect(afterBook?.name, Fixtures.testComic);
    final afterComic = await library.nextInSeries(
      found[Fixtures.testComic]!.id,
    );
    expect(afterComic?.name, Fixtures.testNovel);
    expect(await library.nextInSeries(found[Fixtures.testNovel]!.id), isNull);
  });

  test("the author's folder lists the three books", () async {
    final found = await all();
    expect(
      found.keys,
      unorderedEquals([
        Fixtures.testBook,
        Fixtures.testComic,
        Fixtures.testNovel,
      ]),
    );
    expect(found.values.map((b) => b.type), everyElement(BaseItemKind.book));
    // 12.4's scale: 10000 ticks a page.
    expect(
      found[Fixtures.testComic]!.runTimeTicks,
      Fixtures.bookPages * ticksPerPage,
    );
  });

  test('each file downloads, once, and is what it says', () async {
    final found = await all();
    final expected = {
      Fixtures.testBook: BookFormat.pdf,
      Fixtures.testComic: BookFormat.comic,
      Fixtures.testNovel: BookFormat.epub,
    };
    for (final MapEntry(key: name, value: format) in expected.entries) {
      final file = await books.file(found[name]!);
      expect(detectBookFormat(await file.readAsBytes()), format, reason: name);
      // The second time it comes from the cache: a byte added to the
      // cached copy is still there (a new download would not have it).
      // Not its modification time: opening a book marks it used.
      final length = file.lengthSync();
      file.writeAsBytesSync([0], mode: FileMode.append);
      expect((await books.file(found[name]!)).lengthSync(), length + 1);
    }
    expect(cache.listSync().where((f) => f.path.endsWith('.part')), isEmpty);
  });

  test(
    'the place: saved on page 3, the server says 40 %, continue reading',
    () async {
      final comic = (await all())[Fixtures.testComic]!;
      expect(await library.resumeBooks(), isEmpty);

      await books.savePosition(
        comic.id,
        positionForPage(2, Fixtures.bookPages, comic.runTimeTicks),
      );
      final after = await library.item(comic.id);
      expect(after.userData!.playbackPositionTicks, 20000);
      expect(after.userData!.playedPercentage, closeTo(40, 0.01));
      expect(after.userData!.played, isFalse);
      expect(
        pageForPosition(
          after.userData!.playbackPositionTicks,
          Fixtures.bookPages,
          after.runTimeTicks,
        ),
        2,
      );
      expect((await library.resumeBooks()).map((b) => b.id), [comic.id]);
      // Books stay out of "Continue watching".
      expect(await library.resume(), isEmpty);
    },
  );

  test('read and unread', () async {
    final pdf = (await all())[Fixtures.testBook]!;
    await books.setRead(pdf.id, read: true);
    expect((await library.item(pdf.id)).userData!.played, isTrue);
    await books.setRead(pdf.id, read: false);
    expect((await library.item(pdf.id)).userData!.played, isFalse);
  });

  test('search finds books', () async {
    final found = await library.search('Test Comic');
    expect(found.map((b) => (b.name, b.type)), [
      (Fixtures.testComic, BaseItemKind.book),
    ]);
  });
}
