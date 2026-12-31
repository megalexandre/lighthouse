// What the app tells the test server once it is back: the server takes the
// place, the "watched" and the date as they come (12.4), which is what the
// sync counts on.
@Tags(['server'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:jellyfin_test_server/jellyfin_test_server.dart';
import 'package:lighthouse/api/client_info.dart';
import 'package:lighthouse/api/models/base_item_dto.dart';
import 'package:lighthouse/core/storage.dart';
import 'package:lighthouse/features/auth/data/auth_repository.dart';
import 'package:lighthouse/features/downloads/data/download.dart';
import 'package:lighthouse/features/downloads/data/download_source.dart';
import 'package:lighthouse/features/library/data/library_repository.dart';
import 'package:lighthouse/features/offline/data/offline_library.dart';
import 'package:lighthouse/features/offline/data/watch_log.dart';
import 'package:lighthouse/features/offline/data/watch_server.dart';
import 'package:lighthouse/features/reader/data/book_repository.dart';
import 'package:lighthouse/features/server/data/server_repository.dart';

void main() {
  const client = ClientInfo(deviceId: 'flutter-offline-tests', device: 'tests');
  late TestServer server;
  late JellyfinLibraryRepository library;
  late JellyfinWatchServer watch;
  late JellyfinDownloadSource source;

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
    watch = JellyfinWatchServer(
      session,
      () async => client,
      onUnauthorized: () {},
    );
    source = JellyfinDownloadSource(
      session,
      () async => client,
      onUnauthorized: () {},
    );
  });

  Future<BaseItemDto> named(String name) async =>
      (await library.search(name)).firstWhere((i) => i.name == name);

  test('a place, with when it was', () async {
    final movie = await named(Fixtures.testMovie);
    final at = DateTime.now().subtract(const Duration(days: 1));
    await watch.send(movie.id, WatchChange(at: at, position: 40000000));
    final state = (await watch.states([movie.id]))[movie.id]!;
    expect(state.playbackPositionTicks, 40000000);
    expect(state.played, isFalse);
    expect(
      state.lastPlayedDate!.difference(at).abs(),
      lessThan(const Duration(seconds: 1)),
    );
    expect((await library.resume()).single.id, movie.id);
  });

  test('watched there since: only "watched" goes, the rest stays', () async {
    final movie = await named(Fixtures.testMovie);
    final there = DateTime.now().subtract(const Duration(hours: 1));
    await watch.send(movie.id, WatchChange(at: there, position: 50000000));
    final last = (await watch.states([movie.id]))[movie.id]!.lastPlayedDate;
    final here = WatchChange(
      at: there.subtract(const Duration(hours: 1)),
      position: 0,
      played: true,
    );
    await watch.send(movie.id, here.against(last)!);
    final state = (await watch.states([movie.id]))[movie.id]!;
    expect(state.played, isTrue);
    expect(state.playbackPositionTicks, 50000000);
    expect(
      state.lastPlayedDate!.difference(last!).abs(),
      lessThan(const Duration(seconds: 1)),
    );
  });

  test('states: of many kinds at once, without what is gone', () async {
    final ids = [
      (await named(Fixtures.testMovie)).id,
      (await named(Fixtures.testComic)).id,
      (await named('Track 1')).id,
    ];
    final states = await watch.states([...ids, '0' * 31 + '1']);
    expect(states.keys, unorderedEquals(ids));
  });

  test('the rules for a place are the server’s', () async {
    // Set so by the test server's setup, for its short films.
    expect((await watch.limits()).minResumeDurationSeconds, 0);
    expect((await watch.limits()).maxResumePct, 90);
  });

  test('a page saved by the reader has its date, too', () async {
    final comic = await named(Fixtures.testComic);
    final user = await server.createUser();
    final info = await JellyfinServerRepository(() async => client)
        .probe(server.url);
    final session = await JellyfinAuthRepository(() async => client)
        .login(info, user.name, user.password);
    final books = JellyfinBookRepository(
      session,
      () async => client,
      () async => throw UnimplementedError(),
      MemoryKeyValueStore(),
      onUnauthorized: () {},
    );
    final theirs = JellyfinWatchServer(
      session,
      () async => client,
      onUnauthorized: () {},
    );
    await books.savePosition(comic.id, 20000);
    final state = (await theirs.states([comic.id]))[comic.id]!;
    expect(state.playbackPositionTicks, 20000);
    expect(
      DateTime.now().difference(state.lastPlayedDate!).abs(),
      lessThan(const Duration(minutes: 1)),
    );
  });

  test('downloads browse as the library they came from', () async {
    final downloads = <Download>[];
    for (final name in [Fixtures.testMovie, Fixtures.testComic, 'Track 1']) {
      final described = await source.describe((await named(name)).id);
      downloads.add(described.copyWith(stage: .done));
    }
    final show = await named(Fixtures.testShow);
    for (final episode in await library.seriesEpisodes(show.id)) {
      final described = await source.describe(episode.id);
      downloads.add(described.copyWith(stage: .done));
    }
    final offline = OfflineLibrary(
      downloads.reversed,
      log: () async => const WatchLog(),
      nameOf: (view) => view.name,
    );
    List<String> names(List<BaseItemDto> items) => [
      for (final i in items) i.name,
    ];
    Future<List<String>> listed(OfflineView view) async => names(
      (await offline.children(
        await offline.item(view.id),
        startIndex: 0,
        limit: 99,
      )).items,
    );
    expect(await listed(OfflineView.movies), [Fixtures.testMovie]);
    expect(await listed(OfflineView.shows), [Fixtures.testShow]);
    expect(await listed(OfflineView.music), [Fixtures.testAlbum]);
    expect(await listed(OfflineView.books), [Fixtures.testAuthor]);
    expect(
      names(await offline.seriesEpisodes(show.id)),
      names(await library.seriesEpisodes(show.id)),
    );
    expect(
      names(await offline.seasons(show.id)),
      names(await library.seasons(show.id)),
    );
    expect(
      offline.imageUrl(await offline.item(show.id), maxWidth: 100),
      isNotNull,
    );
  });
}
