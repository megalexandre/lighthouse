// Downloads from the test server: what is kept of an item, and its file
// whole, also when it came in two parts (12.4 answers ranges).
@Tags(['server'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jellyfin_test_server/jellyfin_test_server.dart';
import 'package:lighthouse/api/client_info.dart';
import 'package:lighthouse/api/models/base_item_dto.dart';
import 'package:lighthouse/features/auth/data/auth_repository.dart';
import 'package:lighthouse/features/auth/data/session.dart';
import 'package:lighthouse/features/downloads/data/dio_download_engine.dart';
import 'package:lighthouse/features/downloads/data/download.dart';
import 'package:lighthouse/features/downloads/data/download_engine.dart';
import 'package:lighthouse/features/downloads/data/download_source.dart';
import 'package:lighthouse/features/library/data/library_repository.dart';
import 'package:lighthouse/features/server/data/server_repository.dart';

void main() {
  const client = ClientInfo(
    deviceId: 'flutter-downloads-tests',
    device: 'tests',
  );
  late TestServer server;
  late Session session;
  late JellyfinLibraryRepository library;
  late JellyfinDownloadSource source;
  late Directory dir;

  setUpAll(() async => server = await TestServer.start());
  setUp(() async {
    final user = await server.createUser();
    final info = await JellyfinServerRepository(() async => client)
        .probe(server.url);
    session = await JellyfinAuthRepository(() async => client)
        .login(info, user.name, user.password);
    library = JellyfinLibraryRepository(
      session,
      () async => client,
      onUnauthorized: () {},
    );
    source = JellyfinDownloadSource(
      session,
      () async => client,
      onUnauthorized: () {},
    );
    dir = await Directory.systemTemp.createTemp('downloads-server-');
    addTearDown(() => dir.delete(recursive: true));
  });

  Future<BaseItemDto> named(String name) async =>
      (await library.search(name)).firstWhere((i) => i.name == name);

  Future<File> bring(Download download) async {
    final target = File('${dir.path}/${download.fileName}');
    final engine = DioDownloadEngine();
    final end = engine.events.firstWhere(
      (e) => e is DownloadFinished || e is DownloadFailed,
    );
    await engine.download(await source.request(download, target.uri));
    expect(await end, isA<DownloadFinished>());
    return target;
  }

  test(
    'a movie: its tracks, its extras and its file, without a token',
    () async {
      expect(await source.allowed(), isTrue);
      final download = await source.describe(
        (await named(Fixtures.testMovie)).id,
      );
      expect(download.item.canDownload, isTrue);
      expect(download.source!.mediaStreams, isNotEmpty);
      expect(jsonEncode(download.toJson()), isNot(contains(session.token)));

      final extras = source.extras(download);
      expect(extras.where((e) => e.subtitle != null), isNotEmpty);
      for (final extra in extras) {
        expect(await extra.fetch(), isNotEmpty, reason: extra.name);
      }
      final file = await bring(download);
      expect(await file.length(), download.size);
    },
  );

  test('half a file is completed, not brought again', () async {
    final download = await source.describe(
      (await named(Fixtures.testMovie)).id,
    );
    final whole = await (await bring(download)).readAsBytes();
    final target = File('${dir.path}/${download.fileName}');
    // As an earlier run leaves it.
    final request = await source.request(download, target.uri);
    final http = HttpClient();
    addTearDown(http.close);
    final head = await http.getUrl(request.url);
    request.headers.forEach(head.headers.set);
    final answer = await head.close();
    await answer.drain<void>();
    await target.delete();
    File('${target.path}.part')
        .writeAsBytesSync(whole.sublist(0, whole.length ~/ 2));
    File('${target.path}.date')
        .writeAsStringSync(answer.headers.value('last-modified')!);
    final engine = DioDownloadEngine();
    final first = engine.events.firstWhere((e) => e is DownloadProgressed);
    final end = engine.events.firstWhere((e) => e is DownloadFinished);
    await engine.download(request);
    expect(
      (await first as DownloadProgressed).received,
      greaterThanOrEqualTo(whole.length ~/ 2),
    );
    await end;
    expect(await target.readAsBytes(), whole);
  });

  group('several at once', () {
    Future<List<Download>> filesOf(BaseItemDto item) =>
        source.filesIn(groupOf(item)!);
    List<String> names(List<Download> files) => [
      for (final d in files) d.item.name,
    ];

    test('a series and its season: every episode, with its size', () async {
      final show = await named(Fixtures.testShow);
      final files = await filesOf(show);
      expect(names(files), [
        for (final e in await library.seriesEpisodes(show.id)) e.name,
      ]);
      expect(files, hasLength(Fixtures.episodeCount));
      for (final d in files) {
        // What the list says is what the file is.
        expect(d.size, (await source.describe(d.id)).size);
        expect(d.group?.id, show.id);
        expect(d.isOf(show.id), isTrue);
      }
      final season = (await library.seasons(show.id)).first;
      expect(names(await filesOf(season)), names(files));
      expect(files.first.isOf(season.id), isTrue);
      expect(jsonEncode(files.first.toJson()), isNot(contains(session.token)));
    });

    test('an album: its songs, in order', () async {
      final files = await filesOf(await named(Fixtures.testAlbum));
      expect(names(files), ['Track 1', 'Track 2']);
      expect(files.first.size, greaterThan(0));
      expect(files.first.group?.name, Fixtures.testAlbum);
    });

    test('a folder of books: its books, which know it', () async {
      final views = await library.views();
      final books = views.firstWhere((v) => v.collectionType == 'books');
      final author = (await library.children(
        books,
        startIndex: 0,
        limit: 9,
      )).items.firstWhere((i) => i.name == Fixtures.testAuthor);
      final files = await filesOf(author);
      expect(names(files), [
        Fixtures.testBook,
        Fixtures.testComic,
        Fixtures.testNovel,
      ]);
      // The same group from the list as from the book itself.
      final full = await source.describe(files.first.id);
      expect(files.first.group?.id, author.id);
      expect(full.group, files.first.group);
    });
  });
}
