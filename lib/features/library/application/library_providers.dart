import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../api/models/base_item_dto.dart';
import '../../../core/failure.dart';
import '../../../core/log.dart';
import '../../offline/application/offline_providers.dart';
import '../../offline/data/offline_library.dart';
import '../data/library_repository.dart';

// One provider per thing a screen shows. They all watch the repository,
// which follows the session: signing in as someone else reloads them all.
// Screens retry with ref.invalidate (the app turns automatic retry off).

final userViewsProvider = FutureProvider.autoDispose<List<BaseItemDto>>(
  (ref) => ref.watch(libraryRepositoryProvider).views(),
);

/// How many slides of what the user is in the middle of open the carousel.
const featuredGoingOn = 2;

/// The home carousel's items: first what the user is in the middle of (a
/// movie started, the series of an episode started or next up; at most
/// [featuredGoingOn]), then what was added last; [featuredLimit] in all. A
/// failure of the latest leaves the carousel out (the rows still show); of
/// what is going on, only those slides. Both go to the log.
final featuredProvider = FutureProvider.autoDispose<List<BaseItemDto>>((
  ref,
) async {
  final repository = ref.watch(libraryRepositoryProvider);
  Future<List<BaseItemDto>> orNone(Future<List<BaseItemDto>> items) async {
    try {
      return await items;
    } on Failure catch (e) {
      log.warning('home', 'carousel: what is going on not loaded', e);
      return const [];
    }
  }

  // The rows' own lists (home loads them anyway), asked for side by side
  // with the latest.
  final resumedSoon = orNone(ref.watch(resumeProvider.future));
  final nextSoon = orNone(ref.watch(nextUpProvider.future));
  final List<BaseItemDto> latest;
  try {
    latest = await repository.featured();
  } on Failure catch (e) {
    log.warning('home', 'carousel items not loaded', e);
    rethrow;
  }
  final resumed = await resumedSoon;
  final next = await nextSoon;
  final ids = <String>[];
  for (final item in [...resumed, ...next]) {
    final id = switch (item.type) {
      BaseItemKind.movie => item.id,
      BaseItemKind.episode => item.seriesId,
      _ => null,
    };
    if (id != null && !ids.contains(id)) ids.add(id);
    if (ids.length == featuredGoingOn) break;
  }
  // The whole item, for its overview and pictures.
  final goingOn = await orNone(
    Future.wait([for (final id in ids) repository.item(id)]),
  );
  return [
    ...goingOn,
    ...latest.where((i) => !ids.contains(i.id)),
  ].take(featuredLimit).toList();
});

final resumeProvider = FutureProvider.autoDispose<List<BaseItemDto>>(
  (ref) => ref.watch(libraryRepositoryProvider).resume(),
);

/// Books partly read. Not those read to the end: the reader marks a book
/// read on its last page and keeps that place, and the server (which ends
/// no book's progress by itself, as it does a video's) still lists it.
final resumeBooksProvider = FutureProvider.autoDispose<List<BaseItemDto>>(
  (ref) async => [
    for (final book in await ref.watch(libraryRepositoryProvider).resumeBooks())
      if (!(book.userData?.played ?? false)) book,
  ],
);

final nextUpProvider = FutureProvider.autoDispose<List<BaseItemDto>>(
  (ref) => ref.watch(libraryRepositoryProvider).nextUp(),
);

/// The episode a series plays from: the next one up, which 12.4 gives as
/// the first episode for a series not started. Null for a series watched
/// to the end (then its episodes open instead).
final continueSeriesProvider = FutureProvider.autoDispose
    .family<BaseItemDto?, String>(
      (ref, seriesId) =>
          ref.watch(libraryRepositoryProvider).nextUpOf(seriesId),
    );

/// The episode a season plays from: the series' next one when it is in
/// this season, so the season and the series agree; else the season's
/// first episode not watched to the end (its first for a season not
/// started, though the series goes on in another). Null for a season
/// watched to the end.
final continueSeasonProvider = FutureProvider.autoDispose
    .family<BaseItemDto?, ({String seriesId, String seasonId})>((
      ref,
      season,
    ) async {
      final next = await ref.watch(
        continueSeriesProvider(season.seriesId).future,
      );
      if (next != null && next.seasonId == season.seasonId) return next;
      final episodes = await ref.watch(episodesProvider(season).future);
      return episodes.where((e) => !(e.userData?.played ?? false)).firstOrNull;
    });

/// Recently added, by library id.
final latestProvider = FutureProvider.autoDispose
    .family<List<BaseItemDto>, String>((ref, viewId) async {
      final repository = ref.watch(libraryRepositoryProvider);
      // The connection just came back, and home still shows the libraries
      // of the downloads: the server has none by that id.
      if (OfflineView.of(viewId) != null && !ref.watch(offlineProvider)) {
        return const [];
      }
      return repository.latest(viewId);
    });

final itemProvider = FutureProvider.autoDispose.family<BaseItemDto, String>(
  (ref, id) => ref.watch(libraryRepositoryProvider).item(id),
);

/// A folder of books seen as a series: its first book (whose cover stands
/// for a folder without one of its own), its second (the cover behind;
/// null with one book) and how many books it holds.
typedef BookSeries = ({BaseItemDto first, BaseItemDto? second, int count});

/// [folderId] as a series of books; null when it holds none (a folder of
/// folders, of videos), or they could not be listed (logged): its card is
/// then a plain folder's. Kept while the session lasts: a grid scrolled
/// back does not ask again.
final bookSeriesProvider = FutureProvider.autoDispose
    .family<BookSeries?, String>((ref, folderId) async {
      final repository = ref.watch(libraryRepositoryProvider);
      try {
        final page = await repository.folderBooks(folderId);
        final count = page.totalRecordCount;
        ref.keepAlive();
        if (count == 0 || page.items.isEmpty) return null;
        return (
          first: page.items.first,
          second: page.items.elementAtOrNull(1),
          count: count,
        );
      } on Failure catch (e) {
        log.warning('library', 'books of folder $folderId not listed', e);
        return null;
      }
    });

final seasonsProvider = FutureProvider.autoDispose
    .family<List<BaseItemDto>, String>(
      (ref, seriesId) => ref.watch(libraryRepositoryProvider).seasons(seriesId),
    );

final episodesProvider = FutureProvider.autoDispose
    .family<List<BaseItemDto>, ({String seriesId, String seasonId})>(
      (ref, season) => ref
          .watch(libraryRepositoryProvider)
          .episodes(season.seriesId, season.seasonId),
    );

/// "More like this", by item id.
final similarProvider = FutureProvider.autoDispose
    .family<List<BaseItemDto>, String>(
      (ref, id) => ref.watch(libraryRepositoryProvider).similar(id),
    );

final tracksProvider = FutureProvider.autoDispose
    .family<List<BaseItemDto>, String>(
      (ref, albumId) => ref.watch(libraryRepositoryProvider).tracks(albumId),
    );

/// What the user watched or read changed on the server (something played,
/// stopped, read, or marked). Its value only counts the changes: library
/// grids listen to it and refresh the items they hold in place.
final watchStateProvider = NotifierProvider<WatchState, int>(WatchState.new);

class WatchState extends Notifier<int> {
  @override
  int build() => 0;

  /// Every list that shows watched marks, places or unplayed counts loads
  /// again: those on a screen do (the screens under the player, the
  /// reader, a popover); the others are not alive and load fresh anyway.
  void changed() {
    ref
      ..invalidate(itemProvider)
      ..invalidate(resumeProvider)
      ..invalidate(resumeBooksProvider)
      ..invalidate(nextUpProvider)
      ..invalidate(continueSeriesProvider)
      ..invalidate(latestProvider)
      ..invalidate(seasonsProvider)
      ..invalidate(episodesProvider)
      ..invalidate(tracksProvider)
      ..invalidate(similarProvider);
    state++;
  }
}

/// A library grid: the folder, the items loaded so far and how many exist.
@immutable
class LibraryPage {
  const LibraryPage({
    required this.parent,
    required this.items,
    required this.total,
    this.loadingMore = false,
    this.moreError,
  });

  final BaseItemDto parent;
  final List<BaseItemDto> items;
  final int total;
  final bool loadingMore;

  /// Why the last [LibraryController.loadMore] failed.
  final Failure? moreError;

  bool get hasMore => items.length < total;

  LibraryPage copyWith({
    List<BaseItemDto>? items,
    int? total,
    bool? loadingMore,
    Failure? Function()? moreError,
  }) => LibraryPage(
    parent: parent,
    items: items ?? this.items,
    total: total ?? this.total,
    loadingMore: loadingMore ?? this.loadingMore,
    moreError: moreError == null ? this.moreError : moreError(),
  );
}

final libraryControllerProvider = AsyncNotifierProvider.autoDispose
    .family<LibraryController, LibraryPage, String>(LibraryController.new);

/// Pages through the children of one library or folder. The first page
/// comes with the state; the grid asks for more as it scrolls.
class LibraryController extends AsyncNotifier<LibraryPage> {
  LibraryController(this.parentId);

  final String parentId;

  /// Items per request, as jellyfin-web does.
  static const pageSize = 100;

  LibraryRepository get _repo => ref.read(libraryRepositoryProvider);

  @override
  Future<LibraryPage> build() async {
    final repo = ref.watch(libraryRepositoryProvider);
    // Not invalidated with the other lists: that would bring back only the
    // first page, and the grid would lose its place.
    ref.listen(watchStateProvider, (_, _) => unawaited(_refresh()));
    final parent = await repo.item(parentId);
    final first = await repo.children(parent, startIndex: 0, limit: pageSize);
    return LibraryPage(
      parent: parent,
      items: first.items,
      total: first.totalRecordCount,
    );
  }

  /// The items loaded so far, again, in one request: their watched marks
  /// and places changed. In place, so the grid stays where it was; a
  /// failure keeps what is shown.
  Future<void> _refresh() async {
    final page = state.value;
    if (page == null) return;
    try {
      final fresh = await _repo.children(
        page.parent,
        startIndex: 0,
        limit: math.max(page.items.length, pageSize),
      );
      if (!ref.mounted) return;
      state = AsyncData(
        (state.value ?? page).copyWith(
          items: fresh.items,
          total: fresh.totalRecordCount,
        ),
      );
    } on Failure catch (e) {
      log.warning('library', 'grid not refreshed', e);
    }
  }

  /// Loads the next page, unless one is loading or all are loaded. A
  /// failure is kept in [LibraryPage.moreError]; calling again retries.
  Future<void> loadMore() async {
    final page = state.value;
    if (page == null || page.loadingMore || !page.hasMore) return;
    state = AsyncData(page.copyWith(loadingMore: true, moreError: () => null));
    try {
      final next = await _repo.children(
        page.parent,
        startIndex: page.items.length,
        limit: pageSize,
      );
      if (!ref.mounted) return;
      final items = [...page.items, ...next.items];
      state = AsyncData(
        page.copyWith(
          items: items,
          // An empty page means the count was stale: stop asking.
          total: next.items.isEmpty ? items.length : next.totalRecordCount,
          loadingMore: false,
        ),
      );
    } on Failure catch (e) {
      if (!ref.mounted) return;
      state = AsyncData(page.copyWith(loadingMore: false, moreError: () => e));
    }
  }
}
