import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../api/client_info.dart';
import '../../../api/http_adapter.dart';
import '../../../api/images.dart';
import '../../../api/items.dart';
import '../../../api/jellyfin_api.dart';
import '../../../api/models/base_item_dto.dart';
import '../../../api/models/base_item_dto_query_result.dart';
import '../../../api/models/base_item_person.dart';
import '../../../api/shows.dart';
import '../../../core/failure.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/data/session.dart';
import '../../auth/data/session_client.dart';
import '../../offline/application/offline_providers.dart';
import '../../server/application/connection_controller.dart';

/// Browsing the signed-in user's media. Every method throws a [Failure].
abstract interface class LibraryRepository {
  /// The user's libraries.
  Future<List<BaseItemDto>> views();

  /// One page of what [parent] (a library or folder) shows as a grid.
  Future<BaseItemDtoQueryResult> children(
    BaseItemDto parent, {
    required int startIndex,
    required int limit,
  });

  Future<BaseItemDto> item(String id);

  /// Recently added to the library [viewId].
  Future<List<BaseItemDto>> latest(String viewId);

  /// What the home carousel shows: the movies and series added last,
  /// across the libraries, with their overview.
  Future<List<BaseItemDto>> featured();

  /// Continue watching.
  Future<List<BaseItemDto>> resume();

  /// Continue reading: books partly read, last read first.
  Future<List<BaseItemDto>> resumeBooks();

  /// Next episode of each series in progress.
  Future<List<BaseItemDto>> nextUp();

  /// The episode of [seriesId] to watch next: the one in progress, else the
  /// first one not watched. Null when every episode was watched.
  Future<BaseItemDto?> nextUpOf(String seriesId);

  Future<List<BaseItemDto>> seasons(String seriesId);
  Future<List<BaseItemDto>> episodes(String seriesId, String seasonId);

  /// Every episode of the series, all seasons, in broadcast order.
  Future<List<BaseItemDto>> seriesEpisodes(String seriesId);

  /// Movies, shows, episodes, albums and songs whose name matches
  /// [term].
  Future<List<BaseItemDto>> search(String term);

  /// Tracks of an album, in disc and track order.
  Future<List<BaseItemDto>> tracks(String albumId);

  /// The first [limit] books right inside the folder [folderId], by name,
  /// and how many it holds in all: a series of books (a manga's volumes)
  /// shows its first two on its card, stacked, and counts them.
  Future<BaseItemDtoQueryResult> folderBooks(String folderId, {int limit});

  /// The book after [bookId] in its series (see [nextBookIn]); null when
  /// it is the last, or sits loose in a library (no folder of its own
  /// above it: a series is a folder, as the library's cards show it).
  Future<BaseItemDto?> nextInSeries(String bookId);

  /// Movies or series like [itemId], best match first ("More like this").
  Future<List<BaseItemDto>> similar(String itemId);

  /// The image to show for [item] at about [maxWidth] pixels, or null when
  /// it has none.
  Uri? imageUrl(BaseItemDto item, {required int maxWidth});

  /// A wide picture of [item] (its backdrop), or its own image when it has
  /// no backdrop; null when it has neither.
  Uri? backdropUrl(BaseItemDto item, {required int maxWidth});

  /// [item]'s logo (its name drawn as a picture, on a clear background),
  /// or null when it has none.
  Uri? logoUrl(BaseItemDto item, {required int maxWidth});

  /// [item]'s own backdrop or, for a season or an episode, its series';
  /// null when there is none (no fallback to the poster: the details page
  /// then goes without).
  Uri? wideBackdropUrl(BaseItemDto item, {required int maxWidth});

  /// The photo of someone in the cast, or null when the server has none.
  Uri? personImageUrl(BaseItemPerson person, {required int maxWidth});
}

/// How many items "More like this" shows.
const similarLimit = 16;

/// How many items the home carousel shows.
const featuredLimit = 6;

/// What search looks for, in the order results are shown.
const searchKinds = [
  BaseItemKind.movie,
  BaseItemKind.series,
  BaseItemKind.episode,
  BaseItemKind.musicAlbum,
  BaseItemKind.audio,
  BaseItemKind.book,
];

/// How many items the home rows ask for.
const homeRowLimit = 16;

/// What a grid of [parent]'s children lists: a movie library lists every
/// movie in it, wherever it sits in folders; a plain folder lists what is
/// directly inside. So does a book library, as the server's web client
/// shows it: its folders (an author, a series of mangas), each a grid of
/// its books; listed whole, thirty volumes of a series buried the rest.
({bool recursive, List<BaseItemKind> types}) childrenQuery(
  BaseItemDto parent,
) => switch (parent.collectionType) {
  'movies' => (recursive: true, types: [BaseItemKind.movie]),
  'tvshows' => (recursive: true, types: [BaseItemKind.series]),
  'music' => (recursive: true, types: [BaseItemKind.musicAlbum]),
  'boxsets' => (recursive: true, types: [BaseItemKind.boxSet]),
  _ => (recursive: false, types: const []),
};

/// The book after [bookId] among [books] (a folder's, in its grid's
/// order: by name, which the server pads, so Vol. 9 comes before Vol. 10).
/// When the book names its series, only that series': a folder of one
/// author can hold several. Null when it is the last, or not there.
BaseItemDto? nextBookIn(List<BaseItemDto> books, String bookId) {
  final series = books.where((b) => b.id == bookId).firstOrNull?.seriesName;
  final inSeries = series == null
      ? books
      : [
          for (final b in books)
            if (b.seriesName == series) b,
        ];
  final at = inSeries.indexWhere((b) => b.id == bookId);
  return at < 0 ? null : inSeries.elementAtOrNull(at + 1);
}

/// The item whose picture [item] shows, and that picture's tag: an episode
/// without its own borrows the series' poster; a track, its album's cover.
({String id, String tag})? primaryPictureOf(BaseItemDto item) => switch (item) {
  BaseItemDto(primaryImageTag: final String tag) => (id: item.id, tag: tag),
  BaseItemDto(
    seriesId: final String series,
    seriesPrimaryImageTag: final String tag,
  ) =>
    (id: series, tag: tag),
  BaseItemDto(
    albumId: final String album,
    albumPrimaryImageTag: final String tag,
  ) =>
    (id: album, tag: tag),
  _ => null,
};

/// The item whose backdrop [item]'s page shows: its own or, for a season or
/// an episode, its series'.
({String id, String tag})? wideBackdropOf(BaseItemDto item) => switch (item) {
  BaseItemDto(backdropImageTags: [final tag, ...]) => (id: item.id, tag: tag),
  BaseItemDto(
    parentBackdropItemId: final String parent,
    parentBackdropImageTags: [final tag, ...],
  ) =>
    (id: parent, tag: tag),
  _ => null,
};

/// What the screens browse: the server's library or, while it is away, what
/// was downloaded ([offlineProvider]).
final libraryRepositoryProvider = Provider<LibraryRepository>(
  (ref) => ref.watch(offlineProvider)
      ? ref.watch(offlineLibraryProvider)
      : ref.watch(serverLibraryProvider),
);

final serverLibraryProvider = Provider<LibraryRepository>((ref) {
  final session = ref.watch(
    authControllerProvider.select((auth) => auth.value?.session),
  );
  // Signing out rebuilds the screens still on stage during the transition
  // to login; they get Unauthorized (shown as an error for that moment)
  // instead of an exception escaping the provider.
  if (session == null) return const SignedOutLibraryRepository();
  // Read now, not when a call finishes: by then this provider may be gone
  // (signed out mid-playback), and its ref with it.
  final client = ref.read(clientInfoProvider.future);
  final auth = ref.read(authControllerProvider.notifier);
  final connection = ref.read(connectionProvider.notifier);
  return JellyfinLibraryRepository(
    session,
    () => client,
    onUnauthorized: auth.sessionExpired,
    onReachability: connection.report,
    adapter: ref.read(httpAdapterProvider),
  );
});

class JellyfinLibraryRepository implements LibraryRepository {
  JellyfinLibraryRepository(
    Session session,
    Future<ClientInfo> Function() client, {
    required void Function() onUnauthorized,
    ReachabilityListener? onReachability,
    HttpClientAdapter? adapter,
  }) : _client = SessionClient(
         session,
         client,
         onUnauthorized: onUnauthorized,
         onReachability: onReachability,
         adapter: adapter,
       );

  final SessionClient _client;

  Session get session => _client.session;
  String get _user => _client.userId;

  Future<T> _call<T>(Future<T> Function(JellyfinApi api) request) =>
      _client.call(request);

  @override
  Future<List<BaseItemDto>> views() =>
      _call((api) async => (await api.userViews(_user)).items);

  @override
  Future<BaseItemDtoQueryResult> children(
    BaseItemDto parent, {
    required int startIndex,
    required int limit,
  }) {
    final query = childrenQuery(parent);
    return _call(
      (api) => api.items(
        userId: _user,
        parentId: parent.id,
        recursive: query.recursive,
        includeItemTypes: query.types,
        startIndex: startIndex,
        limit: limit,
      ),
    );
  }

  @override
  Future<BaseItemDto> item(String id) => _call((api) => api.item(_user, id));

  @override
  Future<List<BaseItemDto>> latest(String viewId) =>
      _call((api) => api.latest(_user, parentId: viewId, limit: homeRowLimit));

  @override
  Future<List<BaseItemDto>> featured() => _call(
    (api) async => (await api.items(
      userId: _user,
      recursive: true,
      includeItemTypes: const [BaseItemKind.movie, BaseItemKind.series],
      sortBy: const [ItemSort.dateCreated],
      descending: true,
      limit: featuredLimit,
      fields: const ['Overview'],
    )).items,
  );

  @override
  Future<List<BaseItemDto>> resume() => _call(
    (api) async => (await api.resume(_user, limit: homeRowLimit)).items,
  );

  @override
  Future<List<BaseItemDto>> resumeBooks() => _call(
    (api) async => (await api.resume(
      _user,
      limit: homeRowLimit,
      mediaTypes: const ['Book'],
    )).items,
  );

  @override
  Future<List<BaseItemDto>> nextUp() => _call(
    (api) async => (await api.nextUp(_user, limit: homeRowLimit)).items,
  );

  @override
  Future<BaseItemDto?> nextUpOf(String seriesId) => _call(
    (api) async => (await api.nextUp(
      _user,
      limit: 1,
      seriesId: seriesId,
    )).items.firstOrNull,
  );

  @override
  Future<List<BaseItemDto>> seasons(String seriesId) =>
      _call((api) async => (await api.seasons(_user, seriesId)).items);

  @override
  Future<List<BaseItemDto>> episodes(String seriesId, String seasonId) => _call(
    (api) async =>
        (await api.episodes(_user, seriesId, seasonId: seasonId)).items,
  );

  @override
  Future<List<BaseItemDto>> seriesEpisodes(String seriesId) =>
      _call((api) async => (await api.episodes(_user, seriesId)).items);

  @override
  Future<List<BaseItemDto>> search(String term) => _call(
    (api) async => (await api.items(
      userId: _user,
      recursive: true,
      searchTerm: term,
      includeItemTypes: searchKinds,
      limit: 100,
    )).items,
  );

  @override
  Future<List<BaseItemDto>> tracks(String albumId) => _call(
    (api) async => (await api.items(
      userId: _user,
      parentId: albumId,
      sortBy: const [ItemSort.parentIndex, ItemSort.index, ItemSort.name],
    )).items,
  );

  @override
  Future<BaseItemDtoQueryResult> folderBooks(
    String folderId, {
    int limit = 2,
  }) => _call(
    (api) => api.items(
      userId: _user,
      parentId: folderId,
      includeItemTypes: const [BaseItemKind.book],
      limit: limit,
    ),
  );

  @override
  Future<BaseItemDto?> nextInSeries(String bookId) => _call((api) async {
    final folder = (await api.ancestors(_user, bookId)).firstOrNull;
    // A library is a CollectionFolder: its books are not one series.
    // (12.4 also lists a folder that holds a single book as that book,
    // in the library: a lone author's book is loose there.)
    if (folder?.type != BaseItemKind.folder) return null;
    final books = await api.items(
      userId: _user,
      parentId: folder!.id,
      includeItemTypes: const [BaseItemKind.book],
    );
    return nextBookIn(books.items, bookId);
  });

  @override
  Future<List<BaseItemDto>> similar(String itemId) => _call(
    (api) async =>
        (await api.similar(_user, itemId, limit: similarLimit)).items,
  );

  @override
  Uri? imageUrl(BaseItemDto item, {required int maxWidth}) {
    final source = primaryPictureOf(item);
    if (source == null) return null;
    return itemImageUrl(
      session.server.url,
      source.id,
      ImageType.primary,
      tag: source.tag,
      maxWidth: maxWidth,
    );
  }

  @override
  Uri? logoUrl(BaseItemDto item, {required int maxWidth}) =>
      switch (item.imageTags['Logo']) {
        final String tag => itemImageUrl(
          session.server.url,
          item.id,
          ImageType.logo,
          tag: tag,
          maxWidth: maxWidth,
        ),
        null => null,
      };

  @override
  Uri? backdropUrl(BaseItemDto item, {required int maxWidth}) =>
      switch (item.backdropImageTags) {
        [final tag, ...] => itemImageUrl(
          session.server.url,
          item.id,
          ImageType.backdrop,
          tag: tag,
          maxWidth: maxWidth,
        ),
        _ => imageUrl(item, maxWidth: maxWidth),
      };

  @override
  Uri? wideBackdropUrl(BaseItemDto item, {required int maxWidth}) {
    final source = wideBackdropOf(item);
    if (source == null) return null;
    return itemImageUrl(
      session.server.url,
      source.id,
      ImageType.backdrop,
      tag: source.tag,
      maxWidth: maxWidth,
    );
  }

  @override
  Uri? personImageUrl(BaseItemPerson person, {required int maxWidth}) =>
      switch (person.primaryImageTag) {
        null => null,
        final tag => itemImageUrl(
          session.server.url,
          person.id,
          ImageType.primary,
          tag: tag,
          maxWidth: maxWidth,
        ),
      };
}

/// What the app browses with while nobody is signed in: every call fails
/// with [Unauthorized], and nothing has an image.
class SignedOutLibraryRepository implements LibraryRepository {
  const SignedOutLibraryRepository();

  Future<T> _fail<T>() => Future.error(const Unauthorized());

  @override
  Future<List<BaseItemDto>> views() => _fail();

  @override
  Future<BaseItemDtoQueryResult> children(
    BaseItemDto parent, {
    required int startIndex,
    required int limit,
  }) => _fail();

  @override
  Future<BaseItemDto> item(String id) => _fail();

  @override
  Future<List<BaseItemDto>> latest(String viewId) => _fail();

  @override
  Future<List<BaseItemDto>> featured() => _fail();

  @override
  Future<List<BaseItemDto>> resume() => _fail();

  @override
  Future<List<BaseItemDto>> resumeBooks() => _fail();

  @override
  Future<List<BaseItemDto>> nextUp() => _fail();

  @override
  Future<BaseItemDto?> nextUpOf(String seriesId) => _fail();

  @override
  Future<List<BaseItemDto>> seasons(String seriesId) => _fail();

  @override
  Future<List<BaseItemDto>> episodes(String seriesId, String seasonId) =>
      _fail();

  @override
  Future<List<BaseItemDto>> seriesEpisodes(String seriesId) => _fail();

  @override
  Future<List<BaseItemDto>> search(String term) => _fail();

  @override
  Future<List<BaseItemDto>> tracks(String albumId) => _fail();

  @override
  Future<BaseItemDtoQueryResult> folderBooks(
    String folderId, {
    int limit = 2,
  }) => _fail();

  @override
  Future<BaseItemDto?> nextInSeries(String bookId) => _fail();

  @override
  Uri? imageUrl(BaseItemDto item, {required int maxWidth}) => null;

  @override
  Future<List<BaseItemDto>> similar(String itemId) => _fail();

  @override
  Uri? backdropUrl(BaseItemDto item, {required int maxWidth}) => null;

  @override
  Uri? logoUrl(BaseItemDto item, {required int maxWidth}) => null;

  @override
  Uri? wideBackdropUrl(BaseItemDto item, {required int maxWidth}) => null;

  @override
  Uri? personImageUrl(BaseItemPerson person, {required int maxWidth}) => null;
}
