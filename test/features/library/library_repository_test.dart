import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/client_info.dart';
import 'package:lighthouse/api/models/base_item_dto.dart';
import 'package:lighthouse/core/failure.dart';
import 'package:lighthouse/features/library/data/library_repository.dart';

import '../../support/fake_http.dart';
import '../../support/fakes.dart';

void main() {
  const client = ClientInfo(deviceId: 'dev-1', device: 'pc');

  JellyfinLibraryRepository repo(
    FakeAdapter adapter, {
    void Function()? onUnauthorized,
  }) => JellyfinLibraryRepository(
    testSession,
    () async => client,
    onUnauthorized: onUnauthorized ?? () {},
    adapter: adapter,
  );

  group('what a library grid lists', () {
    BaseItemDto library(String? type) => BaseItemDto(
      id: 'v',
      name: 'v',
      type: BaseItemKind.collectionFolder,
      collectionType: type,
    );

    const cases = [
      ('movies', true, [BaseItemKind.movie]),
      ('tvshows', true, [BaseItemKind.series]),
      ('music', true, [BaseItemKind.musicAlbum]),
      ('boxsets', true, [BaseItemKind.boxSet]),
      ('books', false, <BaseItemKind>[]),
      ('homevideos', false, <BaseItemKind>[]),
      (null, false, <BaseItemKind>[]),
    ];
    for (final (type, recursive, types) in cases) {
      test('$type', () {
        final query = childrenQuery(library(type));
        expect(query.recursive, recursive);
        expect(query.types, types);
      });
    }
  });

  test('children of a movie library: every movie, by name, one page', () async {
    final adapter = FakeAdapter(
      (_) async => json({'Items': <Object>[], 'TotalRecordCount': 0}),
    );
    await repo(adapter)
        .children(TestItems.moviesView, startIndex: 100, limit: 50);
    final query = adapter.requests.single.uri.queryParametersAll;
    expect(query['userId'], [testSession.userId]);
    expect(query['parentId'], [TestItems.moviesView.id]);
    expect(query['recursive'], ['true']);
    expect(query['includeItemTypes'], ['Movie']);
    expect(query['sortBy'], ['SortName']);
    expect(query['startIndex'], ['100']);
    expect(query['limit'], ['50']);
  });

  group('the next book of a series', () {
    Map<String, Object?> book(String id, {String? series}) => {
      'Id': id,
      'Name': id,
      'Type': 'Book',
      'SeriesName': ?series,
    };
    BaseItemDto dto(Map<String, Object?> json) => BaseItemDto.fromJson(json);

    test('the one after it in the folder, none after the last', () {
      final books = [
        for (final id in ['v1', 'v2', 'v3']) dto(book(id)),
      ];
      expect(nextBookIn(books, 'v1')?.id, 'v2');
      expect(nextBookIn(books, 'v3'), isNull);
      expect(nextBookIn(books, 'elsewhere'), isNull);
    });

    test('a book that names its series: the next of that series', () {
      final books = [
        dto(book('a1', series: 'A')),
        dto(book('b1', series: 'B')),
        dto(book('a2', series: 'A')),
        dto(book('loose')),
      ];
      expect(nextBookIn(books, 'a1')?.id, 'a2');
      expect(nextBookIn(books, 'b1'), isNull);
      expect(nextBookIn(books, 'loose'), isNull);
    });

    test('asks for the books of the folder it sits in', () async {
      final adapter = FakeAdapter((options) async {
        if (options.uri.path.endsWith('/Ancestors')) {
          return json([
            {'Id': 'series', 'Name': 'Series', 'Type': 'Folder'},
            {'Id': 'lib', 'Name': 'Mangas', 'Type': 'CollectionFolder'},
          ]);
        }
        return json({
          'Items': [book('v1'), book('v2')],
          'TotalRecordCount': 2,
        });
      });
      expect((await repo(adapter).nextInSeries('v1'))?.id, 'v2');
      final query = adapter.requests.last.uri.queryParametersAll;
      expect(query['parentId'], ['series']);
      expect(query['includeItemTypes'], ['Book']);
      expect(query['sortBy'], ['SortName']);
    });

    test('a book loose in its library has none', () async {
      final adapter = FakeAdapter(
        (_) async => json([
          {'Id': 'lib', 'Name': 'Books', 'Type': 'CollectionFolder'},
        ]),
      );
      expect(await repo(adapter).nextInSeries('v1'), isNull);
      // Its library's books are not asked for.
      expect(adapter.requests, hasLength(1));
    });
  });

  test('a 401 tells the app the session expired, and still fails', () async {
    var expired = 0;
    final r = repo(
      FakeAdapter((_) async => json({}, status: 401)),
      onUnauthorized: () => expired++,
    );
    await expectLater(r.views(), throwsA(isA<Unauthorized>()));
    expect(expired, 1);
  });

  test('other failures do not end the session', () async {
    var expired = 0;
    final r = repo(
      FakeAdapter((_) async => json({}, status: 500)),
      onUnauthorized: () => expired++,
    );
    await expectLater(r.views(), throwsA(isA<ServerError>()));
    expect(expired, 0);
  });

  group('image URL', () {
    final r = repo(FakeAdapter((_) async => json({})));

    test('the item own primary image', () {
      final url = r.imageUrl(
        TestItems.testMovie.copyWith(imageTags: {'Primary': 'tag1'}),
        maxWidth: 300,
      )!;
      expect(url.path, '/Items/movie-1/Images/Primary');
      expect(url.queryParameters, {
        'tag': 'tag1',
        'maxWidth': '300',
        'quality': '90',
      });
      expect(url.origin, testUrl);
    });

    test('an episode without one borrows the series poster', () {
      final url = r.imageUrl(
        TestItems.episodes.first.copyWith(seriesPrimaryImageTag: 'show'),
        maxWidth: 300,
      )!;
      expect(url.path, '/Items/series-1/Images/Primary');
      expect(url.queryParameters['tag'], 'show');
    });

    test('nothing to show', () {
      expect(r.imageUrl(TestItems.hevcMovie, maxWidth: 300), isNull);
    });

    test('a wide picture: the backdrop, else the item own image', () {
      final movie = TestItems.testMovie.copyWith(imageTags: {'Primary': 'p'});
      expect(
        r
            .backdropUrl(
              movie.copyWith(backdropImageTags: ['b1', 'b2']),
              maxWidth: 1280,
            )!
            .path,
        '/Items/movie-1/Images/Backdrop',
      );
      expect(
        r.backdropUrl(movie, maxWidth: 1280)!.path,
        '/Items/movie-1/Images/Primary',
      );
    });
  });
}
