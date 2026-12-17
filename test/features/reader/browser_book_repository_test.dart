import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/client_info.dart';
import 'package:lighthouse/api/models/base_item_dto.dart';
import 'package:lighthouse/core/failure.dart';
import 'package:lighthouse/core/storage.dart';
import 'package:lighthouse/features/reader/data/book_repository.dart';
import 'package:lighthouse/features/reader/data/book_source.dart';

import '../../support/fake_http.dart';
import '../../support/fakes.dart';

/// The web build's books: downloaded into memory and kept in the browser's
/// IndexedDB (a [BlobStore]), as the desktop keeps them in a folder.
void main() {
  const client = ClientInfo(deviceId: 'dev-1', device: 'Firefox');
  final book = TestItems.testComic;
  Uint8List bytesOf(int n, [int seed = 0]) =>
      Uint8List.fromList(List.generate(n, (i) => (i + seed) % 251));
  final content = bytesOf(4096);

  late MemoryBlobStore blobs;
  late MemoryKeyValueStore store;
  setUp(() {
    blobs = MemoryBlobStore();
    store = MemoryKeyValueStore();
  });

  BrowserBookRepository repo(
    FakeAdapter adapter, {
    int cacheLimit = JellyfinBookRepository.defaultCacheLimit,
    BlobStore? into,
  }) => BrowserBookRepository(
    testSession,
    () async => client,
    into ?? blobs,
    store,
    onUnauthorized: () {},
    adapter: adapter,
    cacheLimit: cacheLimit,
  );

  FakeAdapter serving(Uint8List Function(RequestOptions) body) =>
      FakeAdapter((o) async => ResponseBody(Stream.value(body(o)), 200));

  Future<Uint8List> bytes(
    BrowserBookRepository books,
    BaseItemDto item,
  ) async => switch (await books.source(item)) {
    BookBytes(:final bytes) => bytes,
    BookFile() => fail('a browser has no files'),
  };

  test('downloaded once, then read from the browser', () async {
    final adapter = serving((_) => content);
    final books = repo(adapter);
    expect(await bytes(books, book), content);
    expect(adapter.requests.single.path, '/Items/${book.id}/Download');
    // Opened again, even by a new app (the page reloaded): no download.
    expect(await bytes(repo(adapter), book), content);
    expect(adapter.requests, hasLength(1));
    expect(blobs.values.values.single, content);
  });

  test('asked twice while it downloads: one download', () async {
    final release = Completer<void>();
    final adapter = FakeAdapter((_) async {
      await release.future;
      return ResponseBody(Stream.value(content), 200);
    });
    final books = repo(adapter);
    final first = bytes(books, book);
    final second = bytes(books, book);
    release.complete();
    expect(await Future.wait([first, second]), [content, content]);
    expect(adapter.requests, hasLength(1));
  });

  test('past the limit, the book opened longest ago goes', () async {
    final other = book.copyWith(id: 'book-other');
    final adapter = serving((o) => bytesOf(3000, o.path.length));
    // Room for two books of 3000 bytes, not three.
    final books = repo(adapter, cacheLimit: 7000);
    await bytes(books, other);
    await bytes(books, book);
    expect(blobs.values, hasLength(2));
    await bytes(books, other); // Read again: now the latest.
    await bytes(books, TestItems.testNovel);
    expect(blobs.values, hasLength(2));
    // The comic went; "other" and the novel stay.
    expect(
      blobs.values.keys,
      unorderedEquals([
        bookCacheKey(testServer.id, other.id),
        bookCacheKey(testServer.id, TestItems.testNovel.id),
      ]),
    );
  });

  test('a browser that keeps nothing (full) still reads the book', () async {
    final adapter = serving((_) => content);
    final books = repo(adapter, into: _FullBlobs());
    expect(await bytes(books, book), content);
    expect(await bytes(books, book), content);
    expect(adapter.requests, hasLength(2));
  });

  test('a failed download is a failure, and nothing is kept', () async {
    final books = repo(
      FakeAdapter((_) async => ResponseBody(Stream.value(Uint8List(0)), 500)),
    );
    await expectLater(books.source(book), throwsA(isA<Failure>()));
    expect(blobs.values, isEmpty);
  });
}

class _FullBlobs implements BlobStore {
  @override
  Future<Uint8List?> read(String key) async => null;

  @override
  Future<void> write(String key, Uint8List bytes) =>
      Future.error(const StorageFailure('QuotaExceededError'));

  @override
  Future<void> delete(String key) async {}
}
