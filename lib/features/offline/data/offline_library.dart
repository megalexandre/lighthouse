import '../../../api/images.dart';
import '../../../api/models/base_item_dto.dart';
import '../../../api/models/base_item_dto_query_result.dart';
import '../../../api/models/base_item_person.dart';
import '../../../api/models/user_item_data_dto.dart';
import '../../../core/failure.dart';
import '../../../core/plain_text.dart';
import '../../downloads/data/download.dart';
import '../../downloads/data/download_source.dart';
import '../../library/data/library_repository.dart';
import 'watch_log.dart';

/// The libraries of [OfflineLibrary], one per kind of thing. Which of the
/// server's libraries a download came from is not known.
enum OfflineView {
  movies('movies'),
  shows('tvshows'),
  music('music'),
  books('books');

  const OfflineView(this.collectionType);

  /// The server's name for a library of this kind.
  final String collectionType;

  String get id => 'downloads-$name';

  static OfflineView? of(String id) =>
      values.where((v) => v.id == id).firstOrNull;
}

/// Where a picture kept beside a download is: read by `StoredPicture`, as no
/// address reaches it.
const storedPictureScheme = 'lighthouse-download';

/// The user's media while the server is away: what is on this device, as the
/// server described it when it was downloaded, with the watch state this
/// device knows ([WatchLog]). The screens browse it as they do the server's.
/// Anything else is [NotOnDevice].
class OfflineLibrary implements LibraryRepository {
  OfflineLibrary(
    Iterable<Download> downloads, {
    required this._log,
    required this._nameOf,
  }) {
    for (final download in downloads) {
      if (!download.done) continue;
      final item = download.item;
      _entries.add((
        item: item,
        sortName: _sortNameOf(download.itemJson, item),
        added: download.added,
      ));
      _keeper[item.id] = download.id;
      for (final json in download.parents) {
        final parent = BaseItemDto.fromJson(json);
        _parents[parent.id] = (
          item: parent,
          sortName: _sortNameOf(json, parent),
        );
        _keeper.putIfAbsent(parent.id, () => download.id);
        if (parent.type == BaseItemKind.folder) _folderOf[item.id] = parent.id;
      }
    }
    // As the server orders a list, unless something else is asked for.
    _entries.sort((a, b) => a.sortName.compareTo(b.sortName));
  }

  final Future<WatchLog> Function() _log;
  final String Function(OfflineView view) _nameOf;

  final _entries = <({BaseItemDto item, String sortName, DateTime added})>[];
  final _parents = <String, ({BaseItemDto item, String sortName})>{};

  /// Whose folder has the pictures of an item, or of what it belongs to.
  final _keeper = <String, String>{};

  /// The folder a book sits in (its series), by the book's id.
  final _folderOf = <String, String>{};

  /// What the server sorts by: it pads the numbers in a name, so that
  /// Vol. 9 comes before Vol. 10.
  static String _sortNameOf(Map<String, dynamic> json, BaseItemDto item) =>
      plainText(switch (json['SortName']) {
        final String name when name.isNotEmpty => name,
        _ => item.name,
      });

  Iterable<BaseItemDto> _of(Set<BaseItemKind> kinds) => [
    for (final e in _entries)
      if (kinds.contains(e.item.type)) e.item,
  ];

  /// [item] with the user's state as this device knows it.
  static BaseItemDto _seen(BaseItemDto item, WatchLog log) =>
      item.copyWith(userData: log.stateOf(item));

  Future<List<BaseItemDto>> _seenAll(Iterable<BaseItemDto> items) async {
    final log = await _log();
    return [for (final item in items) _seen(item, log)];
  }

  /// A series, a season or an album, with only [inside] in it.
  static BaseItemDto _group(
    BaseItemDto group,
    Iterable<BaseItemDto> inside,
    WatchLog log,
  ) {
    final left = inside.where((i) => !log.stateOf(i).played).length;
    return group.copyWith(
      childCount: inside.length,
      userData: UserItemDataDto(played: left == 0, unplayedItemCount: left),
    );
  }

  Iterable<BaseItemDto> _episodesOf(String seriesId) => _inOrder(
    _of(const {BaseItemKind.episode}).where((e) => e.seriesId == seriesId),
  );

  Iterable<BaseItemDto> _tracksOf(String albumId) => _inOrder(
    _of(const {BaseItemKind.audio}).where((t) => t.albumId == albumId),
  );

  /// By season and episode, or by disc and track.
  static List<BaseItemDto> _inOrder(Iterable<BaseItemDto> items) {
    final sorted = items.toList();
    // The sort is not stable: the order by name decides between equals.
    final at = {for (final (i, item) in sorted.indexed) item.id: i};
    // Specials (season 0) come last, as the server has them.
    int season(BaseItemDto i) => switch (i.parentIndexNumber) {
      null => 1 << 30,
      0 when i.type == BaseItemKind.episode => 1 << 29,
      final int number => number,
    };
    return sorted..sort((a, b) {
      for (final order in [
        season(a).compareTo(season(b)),
        (a.indexNumber ?? 1 << 30).compareTo(b.indexNumber ?? 1 << 30),
      ]) {
        if (order != 0) return order;
      }
      return at[a.id]!.compareTo(at[b.id]!);
    });
  }

  /// The series [seriesId], as downloaded with one of its [episodes].
  BaseItemDto _seriesOf(String seriesId, Iterable<BaseItemDto> episodes) =>
      _parents[seriesId]?.item ??
      BaseItemDto(
        id: seriesId,
        name: episodes.first.seriesName ?? episodes.first.name,
        type: BaseItemKind.series,
      );

  BaseItemDto _albumOf(String albumId, Iterable<BaseItemDto> tracks) =>
      _parents[albumId]?.item ??
      BaseItemDto(
        id: albumId,
        name: tracks.first.album ?? tracks.first.name,
        type: BaseItemKind.musicAlbum,
      );

  /// What [view] lists, in the order of its names, and when each came: a
  /// series, an album or a series of books stands for what is in it.
  List<({BaseItemDto item, DateTime added})> _listOf(
    OfflineView view,
    WatchLog log,
  ) {
    final kinds = switch (view) {
      OfflineView.movies => const {BaseItemKind.movie, BaseItemKind.video},
      OfflineView.shows => const {BaseItemKind.episode},
      OfflineView.music => const {BaseItemKind.audio},
      OfflineView.books => const {BaseItemKind.book},
    };
    final listed = <({BaseItemDto item, String sortName, DateTime added})>[];
    final groups = <String, List<({BaseItemDto item, DateTime added})>>{};
    for (final e in _entries) {
      if (!kinds.contains(e.item.type)) continue;
      final group = switch (view) {
        OfflineView.movies => null,
        OfflineView.shows => e.item.seriesId,
        OfflineView.music => e.item.albumId,
        OfflineView.books => _folderOf[e.item.id],
      };
      if (group == null) {
        listed.add((
          item: _seen(e.item, log),
          sortName: e.sortName,
          added: e.added,
        ));
      } else {
        (groups[group] ??= []).add((item: e.item, added: e.added));
      }
    }
    for (final MapEntry(key: id, value: entries) in groups.entries) {
      final inside = [for (final e in entries) e.item];
      final group = switch (view) {
        OfflineView.shows => _seriesOf(id, inside),
        OfflineView.music => _albumOf(id, inside),
        _ => _parents[id]!.item,
      };
      listed.add((
        item: _group(group, inside, log),
        sortName: _parents[id]?.sortName ?? plainText(group.name),
        added: [for (final e in entries) e.added]
            .reduce((a, b) => a.isAfter(b) ? a : b),
      ));
    }
    listed.sort((a, b) => a.sortName.compareTo(b.sortName));
    return [for (final e in listed) (item: e.item, added: e.added)];
  }

  static List<BaseItemDto> _newestFirst(
    Iterable<({BaseItemDto item, DateTime added})> listed,
  ) => [
    for (final e in listed.toList()..sort((a, b) => b.added.compareTo(a.added)))
      e.item,
  ];

  /// Those left halfway, the last one first.
  Future<List<BaseItemDto>> _resumable(Set<BaseItemKind> kinds) async {
    final log = await _log();
    final left = [
      for (final item in _of(kinds))
        if (log.stateOf(item).playbackPositionTicks > 0) _seen(item, log),
    ]..sort(_lastFirst);
    return left.take(homeRowLimit).toList();
  }

  static int _lastFirst(BaseItemDto a, BaseItemDto b) =>
      _lastPlayed(b).compareTo(_lastPlayed(a));

  static final _never = DateTime.fromMillisecondsSinceEpoch(0);

  static DateTime _lastPlayed(BaseItemDto item) =>
      item.userData?.lastPlayedDate ?? _never;

  BaseItemDto _viewItem(OfflineView view) => BaseItemDto(
    id: view.id,
    name: _nameOf(view),
    type: BaseItemKind.collectionFolder,
    collectionType: view.collectionType,
  );

  @override
  Future<List<BaseItemDto>> views() async {
    final log = await _log();
    return [
      for (final view in OfflineView.values)
        if (_listOf(view, log).isNotEmpty) _viewItem(view),
    ];
  }

  @override
  Future<BaseItemDtoQueryResult> children(
    BaseItemDto parent, {
    required int startIndex,
    required int limit,
  }) async {
    final all = switch (OfflineView.of(parent.id)) {
      final view? => [for (final e in _listOf(view, await _log())) e.item],
      null => await _seenAll(_booksIn(parent.id)),
    };
    return BaseItemDtoQueryResult(
      items: all.skip(startIndex).take(limit).toList(),
      totalRecordCount: all.length,
      startIndex: startIndex,
    );
  }

  @override
  Future<BaseItemDto> item(String id) async {
    final view = OfflineView.of(id);
    if (view != null) return _viewItem(view);
    final log = await _log();
    for (final e in _entries) {
      if (e.item.id == id) return _seen(e.item, log);
    }
    final inside = [
      for (final e in _entries)
        if (e.item.seriesId == id ||
            e.item.seasonId == id ||
            e.item.albumId == id ||
            _folderOf[e.item.id] == id)
          e.item,
    ];
    if (inside.isEmpty) throw NotOnDevice(id);
    final first = inside.first;
    final group =
        _parents[id]?.item ??
        switch (first) {
          _ when first.seriesId == id => _seriesOf(id, inside),
          _ when first.albumId == id => _albumOf(id, inside),
          _ => _seasonOf(id, inside),
        };
    return _group(group, inside, log);
  }

  BaseItemDto _seasonOf(String seasonId, Iterable<BaseItemDto> episodes) =>
      _parents[seasonId]?.item ??
      BaseItemDto(
        id: seasonId,
        name: episodes.first.seasonName ?? '',
        type: BaseItemKind.season,
        indexNumber: episodes.first.parentIndexNumber,
        seriesId: episodes.first.seriesId,
        seriesName: episodes.first.seriesName,
      );

  @override
  Future<List<BaseItemDto>> latest(String viewId) async {
    final view = OfflineView.of(viewId);
    if (view == null) throw NotOnDevice(viewId);
    return _newestFirst(_listOf(view, await _log()))
        .take(homeRowLimit)
        .toList();
  }

  @override
  Future<List<BaseItemDto>> featured() async {
    final log = await _log();
    return _newestFirst([
      ..._listOf(OfflineView.movies, log),
      for (final e in _listOf(OfflineView.shows, log))
        if (e.item.type == BaseItemKind.series) e,
    ]).take(featuredLimit).toList();
  }

  @override
  Future<List<BaseItemDto>> resume() => _resumable(const {
    BaseItemKind.movie,
    BaseItemKind.episode,
    BaseItemKind.video,
  });

  @override
  Future<List<BaseItemDto>> resumeBooks() =>
      _resumable(const {BaseItemKind.book});

  @override
  Future<List<BaseItemDto>> nextUp() async {
    final log = await _log();
    final series = {
      for (final e in _of(const {BaseItemKind.episode}))
        if (e.seriesId case final String id)
          if (log.stateOf(e).played) id,
    };
    final next = <(DateTime, BaseItemDto)>[];
    for (final id in series) {
      final episodes = await seriesEpisodes(id);
      final after = _nextOf(episodes);
      if (after == null) continue;
      final last = episodes
          .map(_lastPlayed)
          .reduce((a, b) => a.isAfter(b) ? a : b);
      next.add((last, after));
    }
    next.sort((a, b) => b.$1.compareTo(a.$1));
    return [for (final (_, e) in next.take(homeRowLimit)) e];
  }

  /// The one in progress; else the first not watched after the last one
  /// watched; else the first not watched.
  static BaseItemDto? _nextOf(List<BaseItemDto> episodes) {
    bool played(BaseItemDto e) => e.userData?.played ?? false;
    final going = [
      for (final e in episodes)
        if ((e.userData?.playbackPositionTicks ?? 0) > 0) e,
    ]..sort(_lastFirst);
    if (going.isNotEmpty) return going.first;
    final last = episodes.lastIndexWhere(played);
    return episodes.skip(last + 1).where((e) => !played(e)).firstOrNull ??
        episodes.where((e) => !played(e)).firstOrNull;
  }

  @override
  Future<BaseItemDto?> nextUpOf(String seriesId) async =>
      _nextOf(await seriesEpisodes(seriesId));

  @override
  Future<List<BaseItemDto>> seasons(String seriesId) async {
    final log = await _log();
    final bySeason = <String, List<BaseItemDto>>{};
    for (final e in _episodesOf(seriesId)) {
      if (e.seasonId case final String id) (bySeason[id] ??= []).add(e);
    }
    return [
      for (final MapEntry(key: id, value: inside) in bySeason.entries)
        _group(_seasonOf(id, inside), inside, log),
    ];
  }

  @override
  Future<List<BaseItemDto>> episodes(String seriesId, String seasonId) =>
      _seenAll(_episodesOf(seriesId).where((e) => e.seasonId == seasonId));

  @override
  Future<List<BaseItemDto>> seriesEpisodes(String seriesId) =>
      _seenAll(_episodesOf(seriesId));

  @override
  Future<List<BaseItemDto>> search(String term) async {
    final wanted = plainText(term.trim());
    final log = await _log();
    return [
      for (final view in OfflineView.values)
        for (final e in _listOf(view, log))
          if (e.item.type case BaseItemKind.series || BaseItemKind.musicAlbum)
            e.item,
      for (final e in _entries) _seen(e.item, log),
    ].where((i) => plainText(i.name).contains(wanted)).toList();
  }

  @override
  Future<List<BaseItemDto>> tracks(String albumId) =>
      _seenAll(_tracksOf(albumId));

  Iterable<BaseItemDto> _booksIn(String folderId) =>
      _of(const {BaseItemKind.book}).where((b) => _folderOf[b.id] == folderId);

  @override
  Future<BaseItemDtoQueryResult> folderBooks(
    String folderId, {
    int limit = 2,
  }) async {
    final books = await _seenAll(_booksIn(folderId));
    return BaseItemDtoQueryResult(
      items: books.take(limit).toList(),
      totalRecordCount: books.length,
      startIndex: 0,
    );
  }

  @override
  Future<BaseItemDto?> nextInSeries(String bookId) async =>
      switch (_folderOf[bookId]) {
        final String folder => nextBookIn(
          await _seenAll(_booksIn(folder)),
          bookId,
        ),
        null => null,
      };

  /// Only the server can tell.
  @override
  Future<List<BaseItemDto>> similar(String itemId) async => const [];

  Uri? _picture(String? ownerId, ImageType type, int maxWidth) =>
      switch (_keeper[ownerId]) {
        final String keeper when ownerId != null => Uri(
          scheme: storedPictureScheme,
          host: 'device',
          pathSegments: [keeper, pictureName(ownerId, type)],
          queryParameters: {'width': '$maxWidth'},
        ),
        _ => null,
      };

  @override
  Uri? imageUrl(BaseItemDto item, {required int maxWidth}) =>
      _picture(primaryPictureOf(item)?.id, ImageType.primary, maxWidth);

  @override
  Uri? backdropUrl(BaseItemDto item, {required int maxWidth}) =>
      item.backdropImageTags.isEmpty
      ? imageUrl(item, maxWidth: maxWidth)
      : _picture(item.id, ImageType.backdrop, maxWidth);

  @override
  Uri? logoUrl(BaseItemDto item, {required int maxWidth}) =>
      item.imageTags.containsKey('Logo')
      ? _picture(item.id, ImageType.logo, maxWidth)
      : null;

  @override
  Uri? wideBackdropUrl(BaseItemDto item, {required int maxWidth}) =>
      _picture(wideBackdropOf(item)?.id, ImageType.backdrop, maxWidth);

  /// Not kept: the cast shows with initials.
  @override
  Uri? personImageUrl(BaseItemPerson person, {required int maxWidth}) => null;
}
