// Bookmarks and highlights kept on the server by the Lighthouse plugin:
// merging two devices' lists, and the repository talking to a fake plugin.
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/client_info.dart';
import 'package:lighthouse/core/storage.dart';
import 'package:lighthouse/features/auth/data/session.dart';
import 'package:lighthouse/features/reader/data/book_repository.dart';
import 'package:lighthouse/features/reader/data/bookmark.dart';
import 'package:lighthouse/features/reader/data/highlight.dart';

import '../../support/fake_http.dart';
import '../../support/fakes.dart';

Highlight mark(
  String id,
  int start, {
  DateTime? updated,
  String note = '',
  bool deleted = false,
  String voice = '',
}) => Highlight(
  id: id,
  start: start,
  end: start + 4,
  color: HighlightColor.yellow,
  text: deleted ? '' : 'text',
  note: note,
  created: DateTime.utc(2026),
  updated: updated,
  deleted: deleted,
  voice: voice,
  voiceLength: voice.isEmpty ? Duration.zero : const Duration(seconds: 3),
);

/// The one book's file in [store] (beside what it remembers of the
/// server).
String bookKey(MemoryKeyValueStore store) =>
    store.values.keys.where((k) => !k.startsWith('annotations-server-')).single;

Bookmark pin(String id, double at, {DateTime? updated, bool deleted = false}) =>
    Bookmark(
      id: id,
      at: at,
      updated: updated ?? DateTime.utc(2026),
      deleted: deleted,
    );

/// The plugin's annotations endpoint, in memory: one document per book,
/// written only at the version read ([PUT] with If-Match), as the plugin.
class FakeAnnotationServer {
  final docs = <String, Map<String, dynamic>>{};
  final versions = <String, int>{};

  /// Runs before a write is answered: another device writing in between.
  void Function()? beforeWrite;
  int writes = 0;
  bool installed = true;

  static final _path = RegExp(r'^/Lighthouse/Api/Books/([^/]+)/Annotations$');

  Future<ResponseBody> answer(RequestOptions options) async {
    final match = _path.firstMatch(options.uri.path);
    if (!installed || match == null) return json('', status: 404);
    final book = match.group(1)!;
    if (options.method == 'GET') {
      return ResponseBody.fromString(
        jsonEncode(docs[book] ?? {}),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
          'etag': ['"${versions[book] ?? 0}"'],
        },
      );
    }
    beforeWrite?.call();
    beforeWrite = null;
    final version = versions[book] ?? 0;
    if (options.headers['If-Match'] != '"$version"') {
      return json('', status: 412);
    }
    writes++;
    docs[book] = jsonDecode(jsonEncode(options.data)) as Map<String, dynamic>;
    versions[book] = version + 1;
    return ResponseBody.fromString(
      '',
      204,
      headers: {
        'etag': ['"${version + 1}"'],
      },
    );
  }

  /// Another device's highlights, written straight to the server.
  void put(String book, List<Highlight> highlights) {
    docs[book] = {
      'highlights': [for (final h in highlights) h.toJson(voice: false)],
    };
    versions[book] = (versions[book] ?? 0) + 1;
  }

  List<Bookmark> bookmarksOf(String book) => [
    for (final b in (docs[book]?['bookmarks'] as List?) ?? const <Object>[])
      Bookmark.fromJson(b)!,
  ];

  List<Highlight> of(String book) => [
    for (final h in (docs[book]?['highlights'] as List?) ?? const <Object>[])
      Highlight.fromJson(h)!,
  ];
}

void main() {
  group('merging two lists', () {
    final early = DateTime.utc(2026, 1, 1);
    final late = DateTime.utc(2026, 1, 2);

    test('each side\'s own are kept, in the book\'s order', () {
      expect(mergedHighlights([mark('a', 9)], [mark('b', 2)]), [
        mark('b', 2),
        mark('a', 9),
      ]);
    });

    test('of two versions of one, the later wins', () {
      final ours = mark('a', 2, updated: early, note: 'old');
      final theirs = mark('a', 2, updated: late, note: 'new');
      expect(mergedHighlights([ours], [theirs]), [theirs]);
      expect(mergedHighlights([theirs], [ours]), [theirs]);
    });

    test('a removal reaches the other side, and stays', () {
      final kept = mark('a', 2, updated: early);
      final removed = mark('a', 2, updated: late, deleted: true);
      expect(mergedHighlights([kept], [removed]), [removed]);
      // Removed at the same time it was edited: removed.
      final tie = mark('a', 2, updated: early, deleted: true);
      expect(mergedHighlights([kept], [tie]), [tie]);
    });

    test('voice notes are this device\'s: kept here, never taken from the '
        'server', () {
      final mine = mark('a', 2, updated: early, voice: '1.wav');
      final edited = mark('a', 2, updated: late, note: 'n');
      final merged = mergedHighlights([mine], [edited]).single;
      expect(merged.note, 'n');
      expect(merged.voice, '1.wav');
      final foreign = mark('b', 5, voice: '2.wav');
      expect(mergedHighlights(const [], [foreign]).single.hasVoice, isFalse);
    });

    test('bookmarks: matched by id, the later wins, a removal stays', () {
      final kept = pin('a', 0.5, updated: early);
      final removed = pin('a', 0.5, updated: late, deleted: true);
      expect(mergedBookmarks([kept, pin('c', 0.9)], [removed, pin('b', 0.1)]), [
        pin('b', 0.1),
        removed,
        pin('c', 0.9),
      ]);
      expect(mergedBookmarks([removed], [kept]), [removed]);
      expect(Bookmark.fromJson(removed.toJson()), removed);
      // Another device's bad entries are dropped.
      for (final bad in [
        {'id': '../x', 'at': 0.5},
        {'id': 'a', 'at': 7},
        {'id': 'a', 'at': '0.5'},
        'a',
      ]) {
        expect(Bookmark.fromJson(bad), isNull);
      }
    });

    test('id, change time and removal survive JSON; the server copy has no '
        'voice', () {
      final h = mark('a', 2, updated: late, voice: '1.wav');
      expect(Highlight.fromJson(h.toJson()), h);
      expect(h.toJson(voice: false), isNot(contains('voice')));
      final gone = h.removedAt(late);
      expect(Highlight.fromJson(gone.toJson()), gone);
      expect(gone.text, isEmpty);
      // An older app's entry: no id, changed when made.
      final old = Highlight.fromJson(
        h.toJson()
          ..remove('id')
          ..remove('updated'),
      )!;
      expect(old.id, isEmpty);
      expect(old.updated, old.created);
      expect(old.withId().id, hasLength(32));
    });
  });

  group('the repository', () {
    late FakeAnnotationServer server;
    late MemoryKeyValueStore laptopStore;

    setUp(() {
      server = FakeAnnotationServer();
      laptopStore = MemoryKeyValueStore();
    });

    JellyfinBookRepository device(
      KeyValueStore store, {
      Session session = testSession,
      FakeAdapter? adapter,
    }) => JellyfinBookRepository(
      session,
      () async => const ClientInfo(deviceId: 'dev-1', device: 'pc'),
      () async => throw UnimplementedError(),
      store,
      onUnauthorized: () {},
      adapter: adapter ?? FakeAdapter(server.answer),
    );

    test('a highlight made on one device shows on another', () async {
      final laptop = device(laptopStore);
      final phone = device(MemoryKeyValueStore());
      await laptop.updateHighlights('book', changed: [mark('a', 2)]);
      expect(server.of('book').map((h) => h.id), ['a']);

      expect(await phone.highlights('book'), isEmpty); // Not asked yet.
      expect(
        (await phone.syncAnnotations('book'))!.highlights.map((h) => h.id),
        ['a'],
      );
      // Kept there too: it opens with it next time.
      expect((await phone.highlights('book')).map((h) => h.id), ['a']);
    });

    test('a highlight removed on one device goes on the other', () async {
      final laptop = device(laptopStore);
      final phone = device(MemoryKeyValueStore());
      await laptop.updateHighlights('book', changed: [mark('a', 2)]);
      await phone.syncAnnotations('book');
      await phone.updateHighlights('book', removed: ['a']);

      expect((await laptop.syncAnnotations('book'))!.highlights, isEmpty);
      expect(await laptop.highlights('book'), isEmpty);
      // The note's words left with it.
      expect(server.of('book').single.deleted, isTrue);
      expect(server.of('book').single.text, isEmpty);
    });

    test('saving brings in what another device saved meanwhile, and does '
        'not remove it', () async {
      final laptop = device(laptopStore);
      await laptop.updateHighlights('book', changed: [mark('a', 2)]);
      server.put('book', [...server.of('book'), mark('b', 9)]);

      final after = await laptop.updateHighlights(
        'book',
        changed: [mark('c', 20)],
      );
      expect(after.highlights.map((h) => h.id), ['a', 'b', 'c']);
      expect(server.of('book').map((h) => h.id), ['a', 'b', 'c']);
    });

    test('another device writing between the read and the write: merged '
        'and written again', () async {
      final laptop = device(laptopStore);
      server.beforeWrite = () => server.put('book', [mark('b', 9)]);
      final after = await laptop.updateHighlights(
        'book',
        changed: [mark('a', 2)],
      );
      expect(after.highlights.map((h) => h.id), ['a', 'b']);
      expect(server.of('book').map((h) => h.id), ['a', 'b']);
      expect(server.writes, 1);
    });

    test('nothing new: nothing written', () async {
      final laptop = device(laptopStore);
      await laptop.updateHighlights('book', changed: [mark('a', 2)]);
      await laptop.syncAnnotations('book');
      await laptop.syncAnnotations('book');
      expect(server.writes, 1);
    });

    test('an edit always wins over the version it edits, even from a clock '
        'ahead', () async {
      final ahead = DateTime.now().toUtc().add(const Duration(days: 1));
      server.put('book', [mark('a', 2, updated: ahead)]);
      final laptop = device(laptopStore);
      await laptop.syncAnnotations('book');
      final edited = await laptop.updateHighlights(
        'book',
        changed: [mark('a', 2, note: 'mine')],
      );
      expect(edited.highlights.single.note, 'mine');
      expect(edited.highlights.single.updated.isAfter(ahead), isTrue);
      expect(server.of('book').single.note, 'mine');
    });

    test(
      'without the plugin: kept on this device, the server asked once',
      () async {
        server.installed = false;
        final adapter = FakeAdapter(server.answer);
        final laptop = device(laptopStore, adapter: adapter);
        expect(
          (await laptop.updateHighlights(
            'book',
            changed: [mark('a', 2)],
          )).highlights,
          [isA<Highlight>()],
        );
        await laptop.updateHighlights('book', changed: [mark('b', 9)]);
        expect(await laptop.syncAnnotations('book'), isNull);
        expect(adapter.requests, hasLength(1));
        expect((await laptop.highlights('book')).map((h) => h.id), ['a', 'b']);
      },
    );

    test('server away: kept here, sent at the next sync', () async {
      var away = true;
      final laptop = device(
        laptopStore,
        adapter: FakeAdapter((o) async {
          if (away) {
            throw DioException.connectionError(
              requestOptions: o,
              reason: 'away',
            );
          }
          return server.answer(o);
        }),
      );
      await laptop.updateHighlights('book', changed: [mark('a', 2)]);
      expect(server.of('book'), isEmpty);
      away = false;
      await laptop.syncAnnotations('book');
      expect(server.of('book').map((h) => h.id), ['a']);
    });

    group('whether the server keeps them', () {
      test('not until a sync finds the plugin; then remembered for the '
          'server', () async {
        final laptop = device(laptopStore);
        expect(await laptop.highlightsKept(), isFalse);
        await laptop.syncAnnotations('book');
        expect(await laptop.highlightsKept(), isTrue);
        // The next session, or another user of this server, knows at once.
        final bob = device(
          laptopStore,
          session: testSession.copyWith(userId: 'bob-id', userName: 'bob'),
        );
        expect(await bob.highlightsKept(), isTrue);
      });

      test('a server without the plugin (404) is remembered as such', () async {
        final laptop = device(laptopStore);
        await laptop.syncAnnotations('book');
        server.installed = false;
        await device(laptopStore).syncAnnotations('book');
        expect(await device(laptopStore).highlightsKept(), isFalse);
      });

      test('while the server is away, the last answer holds', () async {
        await device(laptopStore).syncAnnotations('book');
        final away = device(
          laptopStore,
          adapter: FakeAdapter(
            (o) async => throw DioException.connectionError(
              requestOptions: o,
              reason: 'away',
            ),
          ),
        );
        expect(await away.syncAnnotations('book'), isNull);
        expect(await away.highlightsKept(), isTrue);
      });
    });

    test('each user\'s are their own', () async {
      await device(laptopStore)
          .updateHighlights('book', changed: [mark('a', 2)]);
      server.installed = false;
      final bob = device(
        laptopStore,
        session: testSession.copyWith(userId: 'bob-id', userName: 'bob'),
      );
      expect(await bob.highlights('book'), isEmpty);
    });

    test('a bookmark made on one device shows on another; removed there, '
        'it goes here', () async {
      final laptop = device(laptopStore);
      final phone = device(MemoryKeyValueStore());
      final page = Bookmark.at(0.25);
      await laptop.updateBookmarks('book', added: [page]);
      expect(server.bookmarksOf('book').map((b) => b.id), [page.id]);

      expect((await phone.syncAnnotations('book'))!.bookmarks, [
        isA<Bookmark>().having((b) => b.at, 'at', 0.25),
      ]);
      await phone.updateBookmarks('book', removed: [page.id]);
      expect((await laptop.syncAnnotations('book'))!.bookmarks, isEmpty);
      expect(await laptop.bookmarks('book'), isEmpty);
    });

    test('saving one kind keeps the other, and what a newer app keeps '
        'there', () async {
      final laptop = device(laptopStore);
      server.put('book', [mark('h', 2)]);
      server.docs['book']!['future'] = {'kept': true};
      await laptop.updateBookmarks('book', added: [pin('b', 0.5)]);
      expect(server.of('book').map((h) => h.id), ['h']);
      expect(server.docs['book']!['future'], {'kept': true});

      final after = await laptop.updateHighlights(
        'book',
        changed: [mark('i', 9)],
      );
      expect(server.bookmarksOf('book').map((b) => b.id), ['b']);
      expect(after.bookmarks.map((b) => b.id), ['b']);
      expect(after.highlights.map((h) => h.id), ['h', 'i']);
    });

    test('without the plugin, bookmarks stay on this device, per '
        'book', () async {
      server.installed = false;
      final laptop = device(laptopStore);
      final a = Bookmark.at(0.5);
      await laptop.updateBookmarks('item-1', added: [a, Bookmark.at(0.25)]);
      expect((await laptop.bookmarks('item-1')).map((b) => b.at), [0.25, 0.5]);
      expect(await laptop.bookmarks('item-2'), isEmpty);
      // The key names server, user and book, encoded (no path in it).
      final key = bookKey(laptopStore);
      expect(key, startsWith('annotations-'));
      expect(key, isNot(contains('/')));
      await laptop.updateBookmarks(
        'item-1',
        removed: [for (final b in await laptop.bookmarks('item-1')) b.id],
      );
      // The removals stay, to reach the server once it has the plugin.
      expect(await laptop.bookmarks('item-1'), isEmpty);
    });

    test('a broken file reads as no annotations', () async {
      server.installed = false;
      final laptop = device(laptopStore);
      await laptop.updateBookmarks('book', added: [pin('a', 0.5)]);
      laptopStore.values[bookKey(laptopStore)] = 'not json';
      expect(await laptop.bookmarks('book'), isEmpty);
      expect(await laptop.highlights('book'), isEmpty);
    });

    test('an older app\'s bookmarks move to the user\'s file, get ids and are '
        'sent; odd values are skipped', () async {
      final key =
          'bookmarks-${base64Url.encode(utf8.encode('${testServer.id}\nbook'))}';
      laptopStore.values[key] = '[0.1, "x", 7, -1, 0.9]';
      final laptop = device(laptopStore);

      final read = await laptop.bookmarks('book');
      expect(read.map((b) => b.at), [0.1, 0.9]);
      expect(read.map((b) => b.id.length), [32, 32]);
      expect(laptopStore.values, isNot(contains(key)));
      expect(await laptop.bookmarks('book'), read);
      await laptop.syncAnnotations('book');
      expect(server.bookmarksOf('book'), read);
    });

    test('an older app\'s file moves to the user\'s, gets ids and is sent', () async {
      final old = mark('', 2).toJson()
        ..remove('id')
        ..remove('updated');
      final key =
          'highlights-${base64Url.encode(utf8.encode('${testServer.id}\nbook'))}';
      laptopStore.values[key] = jsonEncode([old]);
      final laptop = device(laptopStore);

      final read = await laptop.highlights('book');
      expect(read.single.id, hasLength(32));
      expect(laptopStore.values, isNot(contains(key)));
      // The same id every time from now on.
      expect((await laptop.highlights('book')).single.id, read.single.id);
      await laptop.syncAnnotations('book');
      expect(server.of('book').single.id, read.single.id);
    });
  });
}
