import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/models/base_item_dto.dart';
import 'package:lighthouse/api/models/user_item_data_dto.dart';
import 'package:lighthouse/core/failure.dart';
import 'package:lighthouse/features/downloads/data/download.dart';
import 'package:lighthouse/features/offline/data/offline_library.dart';
import 'package:lighthouse/features/offline/data/watch_log.dart';

void main() {
  var log = const WatchLog();
  setUp(() => log = const WatchLog());

  var day = 0;
  Download kept(
    String id,
    String type, {
    String? name,
    Map<String, dynamic> more = const {},
    List<Map<String, dynamic>> parents = const [],
    DownloadStage stage = DownloadStage.done,
  }) => Download(
    itemJson: {'Id': id, 'Name': name ?? id, 'Type': type, ...more},
    parents: parents,
    fileName: 'media.bin',
    added: DateTime(2026, 12, ++day),
    stage: stage,
  );
  setUp(() => day = 0);

  const series = {
    'Id': 'series',
    'Name': 'A Series',
    'Type': 'Series',
    'ImageTags': {'Primary': 't', 'Logo': 'l'},
    'BackdropImageTags': ['b'],
  };
  Download episode(int season, int number, {String series = 'series'}) => kept(
    's${season}e$number',
    'Episode',
    more: {
      'SeriesId': series,
      'SeriesName': 'A Series',
      'SeasonId': 'season-$season',
      'SeasonName': 'Season $season',
      'ParentIndexNumber': season,
      'IndexNumber': number,
      'SeriesPrimaryImageTag': 't',
      'ParentBackdropItemId': series,
      'ParentBackdropImageTags': ['b'],
    },
    parents: [
      const {
        'Id': 'series',
        'Name': 'A Series',
        'Type': 'Series',
        'ImageTags': {'Primary': 't', 'Logo': 'l'},
        'BackdropImageTags': ['b'],
      },
      {
        'Id': 'season-$season',
        'Name': 'Season $season',
        'Type': 'Season',
        'IndexNumber': season,
        'SeriesId': series,
      },
    ],
  );

  OfflineLibrary library(List<Download> downloads) => OfflineLibrary(
    downloads,
    log: () async => log,
    nameOf: (view) => view.name,
  );
  List<String> ids(Iterable<BaseItemDto> items) => [
    for (final i in items) i.id,
  ];
  void state(String id, UserItemDataDto data) =>
      log = log.copyWith(known: {...log.known, id: data});
  const watched = UserItemDataDto(played: true);

  test('a library for each kind that is here, none for the others', () async {
    final l = library([
      kept('m', 'Movie'),
      kept('b', 'Book'),
      kept('coming', 'Audio', stage: DownloadStage.queued),
    ]);
    expect([for (final v in await l.views()) v.name], ['movies', 'books']);
    expect((await l.item(OfflineView.movies.id)).collectionType, 'movies');
  });

  test('a grid is by name, the lately added newest first', () async {
    final l = library([
      kept('1', 'Movie', name: 'Vol. 10', more: {'SortName': 'vol. 0010'}),
      kept('2', 'Movie', name: 'Vol. 9', more: {'SortName': 'vol. 0009'}),
      kept('3', 'Movie', name: 'Água'),
    ]);
    final view = await l.item(OfflineView.movies.id);
    final page = await l.children(view, startIndex: 0, limit: 2);
    expect(ids(page.items), ['3', '2']);
    expect(page.totalRecordCount, 3);
    final rest = await l.children(view, startIndex: 2, limit: 2);
    expect(ids(rest.items), ['1']);
    expect(ids(await l.latest(view.id)), ['3', '2', '1']);
  });

  group('a series', () {
    late OfflineLibrary l;
    setUp(
      () => l = library([
        episode(2, 1),
        episode(1, 3),
        episode(0, 1),
        episode(1, 1),
      ]),
    );

    test('stands for its episodes, and counts those left', () async {
      state('s1e1', watched);
      final view = await l.item(OfflineView.shows.id);
      final shown = (await l.children(view, startIndex: 0, limit: 9)).items;
      expect(shown.single.id, 'series');
      expect(shown.single.childCount, 4);
      expect(shown.single.userData!.unplayedItemCount, 3);
      expect(shown.single.userData!.played, isFalse);
    });

    test('its episodes in order, the specials last', () async {
      expect(ids(await l.seriesEpisodes('series')), [
        's1e1',
        's1e3',
        's2e1',
        's0e1',
      ]);
      expect(ids(await l.seasons('series')), [
        'season-1',
        'season-2',
        'season-0',
      ]);
      expect(ids(await l.episodes('series', 'season-1')), ['s1e1', 's1e3']);
      expect((await l.item('season-2')).name, 'Season 2');
    });

    test('goes on after the last one watched', () async {
      expect((await l.nextUpOf('series'))!.id, 's1e1');
      expect(await l.nextUp(), isEmpty, reason: 'not started');
      state('s1e1', watched);
      expect(ids(await l.nextUp()), ['s1e3']);
      state('s2e1', const UserItemDataDto(playbackPositionTicks: 5));
      expect((await l.nextUpOf('series'))!.id, 's2e1');
      for (final id in ['s1e1', 's1e3', 's2e1', 's0e1']) {
        state(id, watched);
      }
      expect(await l.nextUpOf('series'), isNull);
      expect(await l.nextUp(), isEmpty);
    });

    test('its pictures are those kept with an episode', () async {
      final e = (await l.seriesEpisodes('series')).first;
      for (final url in [
        l.imageUrl(e, maxWidth: 300),
        l.wideBackdropUrl(e, maxWidth: 300),
        l.logoUrl(BaseItemDto.fromJson(series), maxWidth: 300),
      ]) {
        expect(url!.scheme, storedPictureScheme);
        // Any of its episodes has them: the first one downloaded.
        expect(url.pathSegments.first, 's2e1');
      }
      expect(
        l.imageUrl(
          const BaseItemDto(
            id: 'other',
            name: 'O',
            type: BaseItemKind.movie,
            imageTags: {'Primary': 't'},
          ),
          maxWidth: 300,
        ),
        isNull,
      );
    });
  });

  test('left halfway: the last one first', () async {
    state(
      'a',
      UserItemDataDto(playbackPositionTicks: 1, lastPlayedDate: DateTime(2025)),
    );
    state(
      'b',
      UserItemDataDto(playbackPositionTicks: 1, lastPlayedDate: DateTime(2026)),
    );
    state('book', const UserItemDataDto(playbackPositionTicks: 1));
    final l = library([
      kept('a', 'Movie'),
      kept('b', 'Movie'),
      kept('c', 'Movie'),
      kept('book', 'Book'),
    ]);
    expect(ids(await l.resume()), ['b', 'a']);
    expect(ids(await l.resumeBooks()), ['book']);
  });

  test('an album and its songs, in order', () async {
    Download track(String id, int disc, int number) => kept(
      id,
      'Audio',
      more: {
        'AlbumId': 'album',
        'Album': 'An Album',
        'ParentIndexNumber': disc,
        'IndexNumber': number,
      },
      parents: [
        {'Id': 'album', 'Name': 'An Album', 'Type': 'MusicAlbum'},
      ],
    );
    final l = library([
      track('c', 2, 1),
      track('b', 1, 2),
      track('a', 1, 1),
      kept('loose', 'Audio'),
    ]);
    expect(ids(await l.tracks('album')), ['a', 'b', 'c']);
    final view = await l.item(OfflineView.music.id);
    expect(ids((await l.children(view, startIndex: 0, limit: 9)).items), [
      'album',
      'loose',
    ]);
  });

  test('books of a series stay together, and follow each other', () async {
    Download volume(int n) => kept(
      'v$n',
      'Book',
      name: 'Manga Vol. $n',
      more: {'SortName': 'manga vol. ${'$n'.padLeft(4, '0')}'},
      parents: [
        {'Id': 'folder', 'Name': 'Manga', 'Type': 'Folder'},
      ],
    );
    final l = library([volume(10), volume(9), kept('loose', 'Book')]);
    final view = await l.item(OfflineView.books.id);
    expect(ids((await l.children(view, startIndex: 0, limit: 9)).items), [
      'loose',
      'folder',
    ]);
    final folder = await l.item('folder');
    expect(ids((await l.children(folder, startIndex: 0, limit: 9)).items), [
      'v9',
      'v10',
    ]);
    expect((await l.folderBooks('folder')).totalRecordCount, 2);
    expect((await l.nextInSeries('v9'))!.id, 'v10');
    expect(await l.nextInSeries('v10'), isNull);
    expect(await l.nextInSeries('loose'), isNull);
  });

  test('search looks among what is here, whatever the accents', () async {
    final l = library([
      kept('m', 'Movie', name: 'O Fabuloso Destino de Amélie'),
      episode(1, 1),
    ]);
    expect(ids(await l.search('amelie')), ['m']);
    expect(ids(await l.search('SERIES')), ['series']);
    expect(await l.search('other'), isEmpty);
  });

  test('anything else is not on the device', () async {
    final l = library([kept('m', 'Movie')]);
    await expectLater(l.item('other'), throwsA(isA<NotOnDevice>()));
    await expectLater(l.latest('view'), throwsA(isA<NotOnDevice>()));
    expect(await l.similar('m'), isEmpty);
  });
}
