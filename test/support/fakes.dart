import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart'
    show
        TargetPlatform,
        ValueListenable,
        ValueNotifier,
        debugDefaultTargetPlatformOverride;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/models/base_item_dto.dart';
import 'package:lighthouse/api/models/base_item_dto_query_result.dart';
import 'package:lighthouse/api/models/base_item_person.dart';
import 'package:lighthouse/api/models/culture_dto.dart';
import 'package:lighthouse/api/models/media_source_info.dart';
import 'package:lighthouse/api/models/media_stream.dart';
import 'package:lighthouse/api/models/playback_report.dart';
import 'package:lighthouse/api/models/server_configuration.dart';
import 'package:lighthouse/api/models/user_configuration.dart';
import 'package:lighthouse/api/models/user_item_data_dto.dart';
import 'package:lighthouse/app.dart';
import 'package:lighthouse/core/device_levels.dart';
import 'package:lighthouse/core/failure.dart';
import 'package:lighthouse/core/floating_window.dart';
import 'package:lighthouse/core/input_kind.dart';
import 'package:lighthouse/core/links.dart';
import 'package:lighthouse/core/storage.dart';
import 'package:lighthouse/core/theme/appearance.dart';
import 'package:lighthouse/core/theme/theme_catalog.dart';
import 'package:lighthouse/core/ticks.dart';
import 'package:lighthouse/core/tizen.dart';
import 'package:lighthouse/core/window.dart';
import 'package:lighthouse/features/auth/data/auth_repository.dart';
import 'package:lighthouse/features/auth/data/session.dart';
import 'package:lighthouse/features/auth/data/session_store.dart';
import 'package:lighthouse/features/downloads/application/downloads_providers.dart';
import 'package:lighthouse/features/library/data/library_repository.dart';
import 'package:lighthouse/features/offline/data/watch_log.dart';
import 'package:lighthouse/features/offline/data/watch_server.dart';
import 'package:lighthouse/features/player/data/audio_focus.dart';
import 'package:lighthouse/features/player/data/media_controls.dart';
import 'package:lighthouse/features/player/data/playback_plan.dart';
import 'package:lighthouse/features/player/data/playback_repository.dart';
import 'package:lighthouse/features/player/data/player_engine.dart';
import 'package:lighthouse/features/reader/application/reader_controller.dart';
import 'package:lighthouse/features/reader/data/book_document.dart';
import 'package:lighthouse/features/reader/data/book_format.dart';
import 'package:lighthouse/features/reader/data/book_repository.dart';
import 'package:lighthouse/features/reader/data/book_source.dart';
import 'package:lighthouse/features/reader/data/bookmark.dart';
import 'package:lighthouse/features/reader/data/highlight.dart';
import 'package:lighthouse/features/reader/data/page_sounds.dart';
import 'package:lighthouse/features/reader/data/quote_sharer.dart';
import 'package:lighthouse/features/reader/data/reader_fonts.dart';
import 'package:lighthouse/features/reader/data/voice_note.dart';
import 'package:lighthouse/features/server/application/connection_controller.dart';
import 'package:lighthouse/features/server/data/page_server.dart';
import 'package:lighthouse/features/server/data/server_info.dart';
import 'package:lighthouse/features/server/data/server_repository.dart';
import 'package:lighthouse/features/server/presentation/connect_screen.dart';
import 'package:lighthouse/features/settings/data/settings_repository.dart';
import 'package:lighthouse/features/settings/presentation/settings_screen.dart';
import 'package:lighthouse/features/streaming/data/network_probe.dart';
import 'package:lighthouse/features/streaming/domain/bitrate.dart';
import 'package:lighthouse/features/streaming/domain/buffer_plan.dart';
import 'package:lighthouse/features/streaming/domain/network_sample.dart';
import 'package:lighthouse/features/streaming/domain/quality_choice.dart';
import 'package:lighthouse/features/streaming/domain/quality_policy.dart';
import 'package:lighthouse/l10n/l10n.dart';
import 'package:lighthouse/router.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_downloads.dart';

const testUrl = 'http://jellyfin.test:8096';

const testServer = ServerInfo(
  url: testUrl,
  id: 'server-id',
  name: 'Test Server',
  version: '12.4.0',
);

const testSession = Session(
  server: testServer,
  userId: 'user-id',
  userName: 'alice',
  token: 'token-1',
);

/// Accepts [testServer] at any address unless [probeFailure] is set, or
/// [answers] says otherwise for that address (a [ServerInfo] or a
/// [Failure]).
class FakeServerRepository implements ServerRepository {
  Failure? probeFailure;
  final answers = <String, Object>{};
  final probed = <String>[];

  @override
  Future<ServerInfo> probe(String input) async {
    probed.add(input);
    if (probeFailure != null) throw probeFailure!;
    return switch (answers[input.trim()]) {
      final ServerInfo server => server,
      final Failure failure => throw failure,
      _ => testServer,
    };
  }
}

/// Knows one user, alice / secret.
class FakeAuthRepository implements AuthRepository {
  /// Thrown by [check]; null means the session is valid.
  Failure? checkFailure;

  /// While set, [check] waits for it: nothing answers.
  Completer<void>? checkGate;

  /// Thrown by [logout].
  Failure? logoutFailure;

  /// While set, [logout] waits for it: the server is slow to answer.
  Future<void>? logoutAnswer;

  final loggedOut = <Session>[];

  @override
  Future<Session> login(
    ServerInfo server,
    String username,
    String password,
  ) async {
    if (username != 'alice' || password != 'secret') {
      throw const Unauthorized();
    }
    return testSession.copyWith(server: server);
  }

  @override
  Future<void> check(Session session) async {
    await checkGate?.future;
    if (checkFailure != null) throw checkFailure!;
  }

  @override
  Future<void> logout(Session session) async {
    loggedOut.add(session);
    await logoutAnswer;
    if (logoutFailure != null) throw logoutFailure!;
  }
}

/// A small catalog, shaped like the fixture library on the test server.
abstract final class TestItems {
  static const moviesView = BaseItemDto(
    id: 'view-movies',
    name: 'Movies',
    type: BaseItemKind.collectionFolder,
    collectionType: 'movies',
  );
  static const showsView = BaseItemDto(
    id: 'view-shows',
    name: 'Shows',
    type: BaseItemKind.collectionFolder,
    collectionType: 'tvshows',
  );
  static const musicView = BaseItemDto(
    id: 'view-music',
    name: 'Music',
    type: BaseItemKind.collectionFolder,
    collectionType: 'music',
  );
  static const views = [moviesView, showsView, musicView];

  static const testMovie = BaseItemDto(
    id: 'movie-1',
    name: 'Test Movie',
    type: BaseItemKind.movie,
    productionYear: 2020,
    runTimeTicks: 92 * 60 * 10000000, // 1h 32m
    officialRating: 'PG',
    overview: 'A movie made for tests.',
  );
  static const hevcMovie = BaseItemDto(
    id: 'movie-2',
    name: 'HEVC Movie',
    type: BaseItemKind.movie,
    productionYear: 2021,
  );

  static const testShow = BaseItemDto(
    id: 'series-1',
    name: 'Test Show',
    type: BaseItemKind.series,
    overview: 'A show made for tests.',
  );
  static const season1 = BaseItemDto(
    id: 'season-1',
    name: 'Season 1',
    type: BaseItemKind.season,
    indexNumber: 1,
    childCount: 3,
    seriesId: 'series-1',
    seriesName: 'Test Show',
  );
  static final episodes = [
    for (var n = 1; n <= 3; n++)
      BaseItemDto(
        id: 'episode-$n',
        name: 'Episode $n',
        type: BaseItemKind.episode,
        indexNumber: n,
        parentIndexNumber: 1,
        seriesId: 'series-1',
        seriesName: 'Test Show',
        seasonId: 'season-1',
        runTimeTicks: 45 * 60 * 10000000,
      ),
  ];

  static const testAlbum = BaseItemDto(
    id: 'album-1',
    name: 'Test Album',
    type: BaseItemKind.musicAlbum,
    albumArtist: 'Test Artist',
  );

  /// Books, shaped like the 12.4 server reports them: a "length" of 10000
  /// ticks per page. Their files are the fixtures (fixtures/media/books).
  static const booksView = BaseItemDto(
    id: 'view-books',
    name: 'Books',
    type: BaseItemKind.collectionFolder,
    collectionType: 'books',
  );
  static const testComic = BaseItemDto(
    id: 'book-comic',
    name: 'Test Comic',
    type: BaseItemKind.book,
    runTimeTicks: 50000,
  );
  static const testBook = BaseItemDto(
    id: 'book-pdf',
    name: 'Test Book',
    type: BaseItemKind.book,
    runTimeTicks: 50000,
  );
  static const testNovel = BaseItemDto(
    id: 'book-epub',
    name: 'Test Novel',
    type: BaseItemKind.book,
    runTimeTicks: 10000000,
  );

  /// A series of books: a folder of the Books library with three
  /// volumes, as a manga's is on disk.
  static const testSeries = BaseItemDto(
    id: 'folder-series',
    name: 'Test Series',
    type: BaseItemKind.folder,
  );
  static final seriesVolumes = [
    for (var n = 1; n <= 3; n++)
      BaseItemDto(
        id: 'series-vol-$n',
        name: 'Test Series Vol. $n',
        type: BaseItemKind.book,
        runTimeTicks: 50000,
      ),
  ];

  static final tracks = [
    for (var n = 1; n <= 2; n++)
      BaseItemDto(
        id: 'track-$n',
        name: 'Track $n',
        type: BaseItemKind.audio,
        indexNumber: n,
        albumId: 'album-1',
        album: 'Test Album',
        albumArtist: 'Test Artist',
        runTimeTicks: 3 * 60 * 10000000,
      ),
  ];
}

/// Serves [TestItems]; [movies] can be replaced (e.g. by hundreds, to
/// page). A method listed in [failures] throws that failure instead.
class FakeLibraryRepository implements LibraryRepository {
  /// The libraries the user sees.
  List<BaseItemDto> viewItems = TestItems.views;

  List<BaseItemDto> movies = [TestItems.testMovie, TestItems.hevcMovie];

  /// The one series (replace it to give it the user's progress).
  BaseItemDto show = TestItems.testShow;

  /// Its season's episodes (replace them for watched marks, overviews, or
  /// none at all).
  List<BaseItemDto> episodeItems = TestItems.episodes;
  List<BaseItemDto> resumeItems = [];

  /// The books (replace one to give it a reading position).
  List<BaseItemDto> books = [
    TestItems.testComic,
    TestItems.testBook,
    TestItems.testNovel,
  ];
  List<BaseItemDto> nextUpItems = [];

  /// The volumes in the series folder (replace them to name their series,
  /// or mark them read).
  List<BaseItemDto> seriesVolumes = TestItems.seriesVolumes;

  /// Method name (views, children, item, latest, resume, nextUp, seasons,
  /// episodes, tracks) → what it throws.
  final failures = <String, Failure>{};

  /// (startIndex, limit) of every children() call.
  final childrenCalls = <(int, int)>[];

  /// Method name → a gate its answer waits for (a page still loading).
  final held = <String, Completer<void>>{};

  Future<T> _answer<T>(String method, T Function() value) async {
    if (held[method] case final gate?) await gate.future;
    if (failures[method] case final Failure f) throw f;
    return value();
  }

  List<BaseItemDto> _childrenOf(String id) => switch (id) {
    'view-movies' => movies,
    'view-shows' => [show],
    'view-music' => [TestItems.testAlbum],
    'view-books' => [...books, TestItems.testSeries],
    'folder-series' => seriesVolumes,
    _ => const [],
  };

  List<BaseItemDto> get _all => [
    ...viewItems,
    TestItems.booksView,
    ...books,
    TestItems.testSeries,
    ...seriesVolumes,
    ...movies,
    show,
    ...seasonItems,
    ...episodeItems,
    TestItems.testAlbum,
    ...TestItems.tracks,
  ];

  /// The item [id], whatever it is; null for none.
  BaseItemDto? find(String id) => _all.where((i) => i.id == id).firstOrNull;

  /// The item with that name.
  BaseItemDto named(String name) => _all.firstWhere((i) => i.name == name);

  @override
  Future<List<BaseItemDto>> views() => _answer('views', () => viewItems);

  @override
  Future<BaseItemDtoQueryResult> children(
    BaseItemDto parent, {
    required int startIndex,
    required int limit,
  }) => _answer('children', () {
    childrenCalls.add((startIndex, limit));
    final all = _childrenOf(parent.id);
    return BaseItemDtoQueryResult(
      items: all.skip(startIndex).take(limit).toList(),
      totalRecordCount: all.length,
      startIndex: startIndex,
    );
  });

  @override
  Future<BaseItemDto> item(String id) => _answer(
    'item',
    () => _all.firstWhere(
      (i) => i.id == id,
      orElse: () => throw const ServerError('HTTP 404', statusCode: 404),
    ),
  );

  @override
  Future<List<BaseItemDto>> latest(String viewId) =>
      _answer('latest', () => _childrenOf(viewId).take(homeRowLimit).toList());

  /// The carousel: [featuredItems], else the movies and [show].
  List<BaseItemDto>? featuredItems;

  @override
  Future<List<BaseItemDto>> featured() =>
      _answer('featured', () => featuredItems ?? [...movies, show]);

  @override
  Future<List<BaseItemDto>> resume() => _answer('resume', () => resumeItems);

  List<BaseItemDto> resumeBookItems = [];

  @override
  Future<List<BaseItemDto>> resumeBooks() =>
      _answer('resumeBooks', () => resumeBookItems);

  @override
  Future<List<BaseItemDto>> nextUp() => _answer('nextUp', () => nextUpItems);

  /// As 12.4 answers: the series' entry in [nextUpItems], else its first
  /// episode while none was watched; nothing once one was (the scenarios
  /// that go on from there name the next one in [nextUpItems]).
  @override
  Future<BaseItemDto?> nextUpOf(String seriesId) => _answer('nextUpOf', () {
    final listed = nextUpItems.where((e) => e.seriesId == seriesId);
    if (listed.isNotEmpty) return listed.first;
    final episodes = episodeItems.where((e) => e.seriesId == seriesId);
    return episodes.any((e) => e.userData?.played ?? false)
        ? null
        : episodes.firstOrNull;
  });

  /// The series' seasons (add one for a series of several).
  List<BaseItemDto> seasonItems = [TestItems.season1];

  @override
  Future<List<BaseItemDto>> seasons(String seriesId) =>
      _answer('seasons', () => seasonItems);

  @override
  Future<List<BaseItemDto>> episodes(String seriesId, String seasonId) =>
      _answer(
        'episodes',
        () => [
          for (final e in episodeItems)
            if (e.seasonId == seasonId) e,
        ],
      );

  @override
  Future<List<BaseItemDto>> search(String term) => _answer('search', () {
    searches.add(term);
    final t = term.toLowerCase();
    return [
      for (final i in _all)
        if (!i.type.isFolder &&
            i.type != BaseItemKind.season &&
            i.name.toLowerCase().contains(t))
          i,
    ];
  });

  /// Every term search() was called with.
  final searches = <String>[];

  @override
  Future<List<BaseItemDto>> seriesEpisodes(String seriesId) =>
      _answer('seriesEpisodes', () => episodeItems);

  @override
  Future<List<BaseItemDto>> tracks(String albumId) =>
      _answer('tracks', () => TestItems.tracks);

  /// The series folder's volumes follow each other; the other books are
  /// loose in the Books library.
  @override
  Future<BaseItemDto?> nextInSeries(String bookId) =>
      _answer('nextInSeries', () => nextBookIn(seriesVolumes, bookId));

  @override
  Future<BaseItemDtoQueryResult> folderBooks(
    String folderId, {
    int limit = 2,
  }) => _answer('folderBooks', () {
    final books = _childrenOf(folderId)
        .where((i) => i.type == BaseItemKind.book)
        .toList();
    return BaseItemDtoQueryResult(
      items: books.take(limit).toList(),
      totalRecordCount: books.length,
      startIndex: 0,
    );
  });

  /// What "More like this" lists (none unless a scenario says so).
  List<BaseItemDto> similarItems = [];

  @override
  Future<List<BaseItemDto>> similar(String itemId) =>
      _answer('similar', () => similarItems);

  /// No images: widget tests make no HTTP requests.
  @override
  Uri? imageUrl(BaseItemDto item, {required int maxWidth}) => null;

  @override
  Uri? backdropUrl(BaseItemDto item, {required int maxWidth}) => null;

  /// A logo for each item with one (its 'Logo' image tag); the test
  /// server answers nothing at that address, as for every image here.
  @override
  Uri? logoUrl(BaseItemDto item, {required int maxWidth}) =>
      item.imageTags.containsKey('Logo')
      ? Uri.parse('$testUrl/Items/${item.id}/Images/Logo')
      : null;

  @override
  Uri? wideBackdropUrl(BaseItemDto item, {required int maxWidth}) => null;

  @override
  Uri? personImageUrl(BaseItemPerson person, {required int maxWidth}) => null;
}

/// Plans every item for direct play from a fake URL, and records the
/// reports. A method listed in [failures] throws that failure instead.
class FakePlaybackRepository implements PlaybackRepository {
  final failures = <String, Failure>{};

  /// The files', in bits per second.
  int? bitrate;
  final started = <PlaybackProgressInfo>[];
  final progress = <PlaybackProgressInfo>[];
  final stopped = <PlaybackStopInfo>[];

  /// itemId → played, from [setPlayed].
  final played = <String, bool>{};

  /// Tiles asked for, as `itemId/width/index`, and what they return.
  final tilesAsked = <String>[];

  /// The media source of each tile asked for.
  final tileSources = <String>[];
  Uint8List? tile;

  @override
  Future<Uint8List> trickplayTile(
    String itemId, {
    required String mediaSourceId,
    required int width,
    required int index,
  }) async {
    tilesAsked.add('$itemId/$width/$index');
    tileSources.add(mediaSourceId);
    if (failures['tile'] case final Failure f) throw f;
    return tile ?? Uint8List(0);
  }

  static Uri urlFor(String itemId, {int attempt = 0}) =>
      Uri.parse('$testUrl/Videos/$itemId/stream?static=true&attempt=$attempt');

  /// The tracks of every plan, numbered like the Test Movie on a real
  /// server: an external Portuguese .srt first, then the file's video,
  /// two audio tracks and an English subtitle.
  static const streams = [
    MediaStream(
      index: 0,
      type: MediaStreamType.subtitle,
      language: 'por',
      displayTitle: 'Portuguese - SUBRIP - External',
      isExternal: true,
      deliveryMethod: SubtitleDeliveryMethod.external,
      deliveryUrl: '/Videos/x/x/Subtitles/0/0/Stream.subrip?ApiKey=k',
    ),
    MediaStream(index: 1, type: MediaStreamType.video),
    MediaStream(
      index: 2,
      type: MediaStreamType.audio,
      language: 'eng',
      displayTitle: 'English - AAC - Mono - Default',
      isDefault: true,
    ),
    MediaStream(
      index: 3,
      type: MediaStreamType.audio,
      language: 'por',
      displayTitle: 'Português - Portuguese - AAC - Mono',
    ),
    MediaStream(
      index: 4,
      type: MediaStreamType.subtitle,
      language: 'eng',
      displayTitle: 'English - SUBRIP',
      deliveryMethod: SubtitleDeliveryMethod.embed,
    ),
  ];

  /// How plans play; set to transcode to test track changes that need a
  /// new stream.
  PlayMethod method = PlayMethod.directPlay;

  /// Subtitle the server suggests (null: none).
  int? defaultSubtitle;

  /// How high the video of every plan is, in pixels (null: not said).
  int? videoHeight;

  /// And how wide (null: not said).
  int? videoWidth;

  /// (start, audio, subtitle) of every prepare() call.
  final prepareCalls = <(Duration, int?, int?)>[];

  /// The limit of the last prepare() call. A file over it is converted, as
  /// the server does.
  QualityLimit? limit;

  /// Whether the server converts. If not, a limit only advised gives way.
  bool converts = true;

  @override
  Future<PlaybackPlan> prepare(
    BaseItemDto item, {
    Duration start = Duration.zero,
    int? audioStreamIndex,
    int? subtitleStreamIndex,
    String? mediaSourceId,
    QualityLimit? limit,
  }) async {
    if (failures['prepare'] case final Failure f) throw f;
    this.limit = limit;
    final givesWay = !converts && (limit?.advised ?? false);
    final most = givesWay ? null : limit?.bitrate;
    final fits = most == null || (bitrate ?? 0) <= most.bitsPerSecond;
    final method = fits ? this.method : PlayMethod.transcode;
    prepareCalls.add((start, audioStreamIndex, subtitleStreamIndex));
    final subtitle = subtitleStreamIndex ?? defaultSubtitle;
    return PlaybackPlan(
      item: item,
      source: MediaSourceInfo(
        id: item.id,
        bitrate: bitrate,
        supportsDirectPlay: method != PlayMethod.transcode,
        mediaStreams: [
          for (final s in streams)
            s.type == MediaStreamType.video &&
                    (videoHeight != null || videoWidth != null)
                ? s.copyWith(
                    height: videoHeight ?? s.height,
                    width: videoWidth ?? s.width,
                  )
                : s,
        ],
        defaultAudioStreamIndex: 2,
      ),
      playSessionId: 'play-session',
      method: method,
      url: urlFor(item.id, attempt: prepareCalls.length - 1),
      headers: const {'Authorization': 'MediaBrowser Token="token-1"'},
      start: start,
      audioStreamIndex: audioStreamIndex ?? 2,
      subtitleStreamIndex: subtitle == null || subtitle < 0 ? null : subtitle,
      limit: most,
    );
  }

  @override
  Future<void> reportStart(PlaybackProgressInfo info) async =>
      started.add(info);

  @override
  Future<void> reportProgress(PlaybackProgressInfo info) async =>
      progress.add(info);

  /// Thrown by reportStopped, when set (the server gone).
  Failure? stopFailure;

  @override
  Future<void> reportStopped(PlaybackStopInfo info) async {
    if (stopFailure case final Failure f) throw f;
    stopped.add(info);
  }

  @override
  Future<UserItemDataDto> setPlayed(
    String itemId, {
    required bool played,
  }) async {
    if (failures['setPlayed'] case final Failure f) throw f;
    this.played[itemId] = played;
    return UserItemDataDto(played: played);
  }

  /// itemId → place, from [setPosition].
  final positions = <String, Duration>{};

  /// What the server does with a place set by hand ([TestApp] has it take
  /// the item off, or put it back on, Continue watching).
  void Function(String itemId, Duration position)? onPosition;

  @override
  Future<UserItemDataDto> setPosition(String itemId, Duration position) async {
    if (failures['setPosition'] case final Failure f) throw f;
    positions[itemId] = position;
    onPosition?.call(itemId, position);
    return UserItemDataDto(playbackPositionTicks: durationToTicks(position));
  }
}

/// The server's side of what is watched offline. A place or a "read" of a
/// book sent here ends up where the reader's own calls do ([TestApp.books]).
class FakeWatchServer implements WatchServer {
  FakeWatchServer(this._app);

  final TestApp _app;

  /// Thrown by every call: the server is away.
  Failure? failure;

  /// Thrown for the change of one item, by id.
  final refused = <String, Failure>{};

  /// What it has of an item, by id; else what the library's item says.
  final has = <String, UserItemDataDto>{};

  /// No longer there.
  final gone = <String>{};
  ServerConfiguration rules = const ServerConfiguration();

  /// Every change it took, in order.
  final sent = <(String, WatchChange)>[];

  /// The ids of each question about states.
  final asked = <List<String>>[];

  @override
  Future<Map<String, UserItemDataDto>> states(List<String> ids) async {
    if (failure case final Failure f) throw f;
    asked.add(ids);
    return {
      for (final id in ids)
        if (!gone.contains(id))
          id:
              has[id] ??
              _app.library.find(id)?.userData ??
              const UserItemDataDto(),
    };
  }

  @override
  Future<ServerConfiguration> limits() async {
    if (failure case final Failure f) throw f;
    return rules;
  }

  @override
  Future<UserItemDataDto> send(String itemId, WatchChange change) async {
    if (failure ?? refused[itemId] case final Failure f) throw f;
    sent.add((itemId, change));
    if (_app.library.find(itemId)?.type == BaseItemKind.book) {
      if (change.position case final int position) {
        _app.books.saved.add((itemId, position));
      }
      if (change.played case final bool read) _app.books.read[itemId] = read;
    }
    final before = (await states([itemId]))[itemId]!;
    return has[itemId] = before.copyWith(
      playbackPositionTicks: change.position ?? before.playbackPositionTicks,
      played: change.played ?? before.played,
      lastPlayedDate: change.at,
    );
  }
}

/// A network of a [speed] the test sets; none: it cannot be measured.
class FakeNetworkProbe implements NetworkProbe {
  Bitrate? speed;

  /// How many times it was measured.
  int measured = 0;

  @override
  Future<Bitrate?> measure() async {
    measured++;
    return speed;
  }
}

/// A player that plays nothing: tests move it with [advance], [finish]...
class FakePlayerEngine implements PlayerEngine {
  Uri? openedUrl;
  Map<String, String>? openedHeaders;
  Duration? openedStart;
  BufferPlan? openedBuffer;
  bool disposed = false;

  /// Thrown by [open], when set.
  Object? openError;

  @override
  Duration position = Duration.zero;
  @override
  Duration duration = Duration.zero;
  @override
  bool playing = false;

  final _position = StreamController<Duration>.broadcast();
  final _duration = StreamController<Duration>.broadcast();
  final _playing = StreamController<bool>.broadcast();
  final _buffering = StreamController<bool>.broadcast();
  final _completed = StreamController<void>.broadcast();
  final _error = StreamController<String>.broadcast();

  @override
  Future<void> open(
    Uri url, {
    required BufferPlan buffer,
    Map<String, String> headers = const {},
    Duration start = Duration.zero,
    bool video = true,
  }) async {
    if (openError case final Object e) throw e;
    openedUrl = url;
    openedVideo = video;
    opened.add(url);
    openedHeaders = headers;
    openedStart = start;
    openedBuffer = buffer;
    // As in a browser: a new stream starts at normal speed.
    rate = 1;
    position = start;
    duration = const Duration(minutes: 10);
    _duration.add(duration);
    _position.add(position);
    _setPlaying(true);
  }

  void _setPlaying(bool value) {
    playing = value;
    _playing.add(value);
  }

  /// Moves the position forward, as playing does.
  void advance(Duration by) {
    position += by;
    _position.add(position);
  }

  /// The stream breaks off where it is (connection lost): it ends, the
  /// position stays.
  void breakOff() {
    _setPlaying(false);
    _completed.add(null);
  }

  /// Plays to the end.
  void finish() {
    position = duration;
    _position.add(position);
    _setPlaying(false);
    _completed.add(null);
  }

  @override
  Future<void> play() async => _setPlaying(true);

  @override
  Future<void> pause() async => _setPlaying(false);

  @override
  Future<void> playOrPause() async => _setPlaying(!playing);

  /// Every seek asked for, in order.
  final seeks = <Duration>[];

  @override
  Future<void> seek(Duration to) async {
    seeks.add(to);
    position = to;
    _position.add(to);
  }

  @override
  Stream<Duration> get positionStream => _position.stream;
  @override
  Stream<Duration> get durationStream => _duration.stream;
  @override
  Stream<bool> get playingStream => _playing.stream;
  @override
  Stream<bool> get bufferingStream => _buffering.stream;
  @override
  Stream<void> get completedStream => _completed.stream;
  @override
  Stream<String> get errorStream => _error.stream;

  @override
  Duration buffer = Duration.zero;
  final _buffer = StreamController<Duration>.broadcast();
  @override
  Stream<Duration> get bufferStream => _buffer.stream;

  /// Add to it what the engine would see of the stream loading.
  final loading = StreamController<NetworkSample>.broadcast();

  @override
  Stream<NetworkSample> get networkSamples => loading.stream;

  /// The media loaded up to [to].
  void buffered(Duration to) {
    buffer = to;
    _buffer.add(to);
  }

  @override
  double rate = 1;
  final _rate = StreamController<double>.broadcast();
  @override
  Stream<double> get rateStream => _rate.stream;
  @override
  Future<void> setRate(double r) async {
    rate = r;
    _rate.add(r);
  }

  /// Every track change, in order: `audio 2`, `subtitle no`, `add PATH`.
  final trackLog = <String>[];

  @override
  EngineTrack audioTrack = (id: 'auto', language: null, title: null);
  @override
  EngineTrack subtitleTrack = (id: 'auto', language: null, title: null);

  @override
  Future<void> selectAudioTrack(String mpvId) async {
    trackLog.add('audio $mpvId');
    audioTrack = (id: mpvId, language: null, title: null);
  }

  @override
  Future<void> selectSubtitleTrack(String mpvId) async {
    trackLog.add('subtitle $mpvId');
    subtitleTrack = (id: mpvId, language: null, title: null);
  }

  @override
  Future<void> addSubtitle(Uri url, {String? title, String? language}) async {
    trackLog.add('add ${url.path}');
    subtitleTrack = (id: '$url', language: language, title: title);
  }

  @override
  double volume = 100;
  @override
  bool muted = false;
  final _volume = StreamController<double>.broadcast();
  final _muted = StreamController<bool>.broadcast();

  @override
  Stream<double> get volumeStream => _volume.stream;
  @override
  Stream<bool> get mutedStream => _muted.stream;

  @override
  Future<void> setVolume(double v) async {
    volume = v.clamp(0, 100).toDouble();
    _volume.add(volume);
  }

  @override
  Future<void> setMuted(bool m) async {
    muted = m;
    _muted.add(m);
  }

  /// URLs opened, in order (a transcode track change reopens).
  final opened = <Uri>[];

  @override
  Widget buildVideo() => const ColoredBox(color: Color(0xFF000000));

  /// Whether what it opened last was opened with its picture.
  bool openedVideo = true;

  /// What [setSubtitleLift] was last given.
  double subtitleLift = 0;

  @override
  void setSubtitleLift(double pixels) => subtitleLift = pixels;

  @override
  Future<Map<String, String>> diagnostics() async => {};

  @override
  Future<void> dispose() async {
    disposed = true;
    await loading.close();
    await _position.close();
    await _duration.close();
    await _playing.close();
    await _buffering.close();
    await _completed.close();
    await _error.close();
    await _volume.close();
    await _muted.close();
    await _buffer.close();
    await _rate.close();
  }
}

/// Settings kept in memory; [failures] as in the other fakes.
class FakeSettingsRepository implements SettingsRepository {
  UserConfiguration config = const UserConfiguration();
  QualityChoice choice = const AutomaticQuality();
  final failures = <String, Failure>{};

  @override
  Future<UserConfiguration> userConfiguration() async {
    if (failures['userConfiguration'] case final Failure f) throw f;
    return config;
  }

  @override
  Future<UserConfiguration> updateUserConfiguration({
    String? audioLanguage,
    String? subtitleLanguage,
    SubtitlePlaybackMode? subtitleMode,
    bool? nextEpisodeAutoPlay,
  }) async {
    if (failures['update'] case final Failure f) throw f;
    return config = config.copyWith(
      audioLanguagePreference: audioLanguage ?? config.audioLanguagePreference,
      subtitleLanguagePreference:
          subtitleLanguage ?? config.subtitleLanguagePreference,
      subtitleMode: subtitleMode ?? config.subtitleMode,
      enableNextEpisodeAutoPlay:
          nextEpisodeAutoPlay ?? config.enableNextEpisodeAutoPlay,
    );
  }

  /// As long as the server's (hundreds), so pickers must filter.
  @override
  Future<List<CultureDto>> languages() async => [
    const CultureDto(displayName: 'English', threeLetterIsoLanguageName: 'eng'),
    const CultureDto(
      displayName: 'Portuguese',
      threeLetterIsoLanguageName: 'por',
    ),
    for (var i = 0; i < 300; i++)
      CultureDto(
        displayName: 'Language $i',
        threeLetterIsoLanguageName: 'x${i.toString().padLeft(2, '0')}',
      ),
  ];

  @override
  Future<QualityChoice> quality() async => choice;

  @override
  Future<void> setQuality(QualityChoice quality) async => choice = quality;

  SwipeSettings swipeSettings = const SwipeSettings();

  @override
  Future<SwipeSettings> swipes() async => swipeSettings;

  @override
  Future<void> setSwipes(SwipeSettings swipes) async => swipeSettings = swipes;

  bool wifiOnly = true;

  @override
  Future<bool> downloadsWifiOnly() async => wifiOnly;

  @override
  Future<void> setDownloadsWifiOnly({required bool wifiOnly}) async =>
      this.wifiOnly = wifiOnly;
}

/// Serves the fixture files and records what the reader saves.
class FakeBookRepository implements BookRepository {
  final failures = <String, Failure>{};

  /// (itemId, positionTicks) of every save.
  final saved = <(String, int)>[];

  /// itemId → read, from setRead.
  final read = <String, bool>{};

  /// More books for a test: item id → path.
  final extraFiles = <String, String>{};

  static final files = {
    'book-comic': 'fixtures/media/books/Test Author/Test Comic/Test Comic.cbz',
    'book-pdf': 'fixtures/media/books/Test Author/Test Book/Test Book.pdf',
    'book-epub': 'fixtures/media/books/Test Author/Test Novel/Test Novel.epub',
    // The series' volumes: comics of five pages.
    for (var n = 1; n <= 3; n++)
      'series-vol-$n':
          'fixtures/media/books/Test Author/Test Comic/Test Comic.cbz',
  };

  @override
  Future<BookSource> source(BaseItemDto book) async {
    if (failures['file'] case final Failure f) throw f;
    return BookFile(extraFiles[book.id] ?? files[book.id]!);
  }

  @override
  Future<void> savePosition(String itemId, int positionTicks) async {
    if (failures['save'] case final Failure f) throw f;
    saved.add((itemId, positionTicks));
  }

  @override
  Future<void> setRead(String itemId, {required bool read}) async {
    if (failures['read'] case final Failure f) throw f;
    this.read[itemId] = read;
  }

  /// itemId → bookmarks, as saved (the removed ones gone).
  final bookmarksOf = <String, List<Bookmark>>{};

  /// itemId → bookmarks the server has besides, given at the next sync.
  final remoteBookmarksOf = <String, List<Bookmark>>{};

  @override
  Future<List<Bookmark>> bookmarks(String itemId) async {
    if (failures['bookmarks'] case final Failure f) throw f;
    return bookmarksOf[itemId] ?? const [];
  }

  @override
  Future<BookAnnotations> updateBookmarks(
    String itemId, {
    List<Bookmark> added = const [],
    List<String> removed = const [],
  }) async {
    if (failures['updateBookmarks'] case final Failure f) throw f;
    final byId = {
      for (final b in bookmarksOf[itemId] ?? const <Bookmark>[]) b.id: b,
    };
    for (final b in added) {
      byId[b.id] = b;
    }
    removed.forEach(byId.remove);
    bookmarksOf[itemId] = byId.values.toList()..sort(byPosition);
    return _annotationsOf(itemId);
  }

  BookAnnotations _annotationsOf(String itemId) => (
    bookmarks: bookmarksOf[itemId] ?? const <Bookmark>[],
    highlights: highlightsOf[itemId] ?? const <Highlight>[],
  );

  /// itemId → highlights, as saved (the removed ones gone).
  final highlightsOf = <String, List<Highlight>>{};

  /// itemId → highlights the server has besides, given at the next sync.
  final remoteHighlightsOf = <String, List<Highlight>>{};

  @override
  Future<List<Highlight>> highlights(String itemId) async {
    if (failures['highlights'] case final Failure f) throw f;
    return highlightsOf[itemId] ?? const [];
  }

  @override
  Future<BookAnnotations> updateHighlights(
    String itemId, {
    List<Highlight> changed = const [],
    List<String> removed = const [],
  }) async {
    if (failures['updateHighlights'] case final Failure f) throw f;
    final byId = {
      for (final h in highlightsOf[itemId] ?? const <Highlight>[]) h.id: h,
    };
    for (final h in changed) {
      byId[h.id] = h;
    }
    removed.forEach(byId.remove);
    highlightsOf[itemId] = byId.values.toList()..sort(byPlace);
    return _annotationsOf(itemId);
  }

  /// Whether this device remembers the server keeping highlights (the
  /// Lighthouse plugin answering there).
  bool annotationsKept = true;

  /// What the server says at the next sync: true, the plugin answers;
  /// false, it has none (404); null, the server is away.
  bool? pluginAnswers = true;

  @override
  Future<bool> highlightsKept() async => annotationsKept;

  @override
  Future<BookAnnotations?> syncAnnotations(String itemId) async {
    final answers = pluginAnswers;
    if (answers == null) return null;
    annotationsKept = answers;
    if (!answers) return null;
    highlightsOf[itemId] = [
      for (final h in mergedHighlights(
        highlightsOf[itemId] ?? const [],
        remoteHighlightsOf.remove(itemId) ?? const [],
      ))
        if (!h.deleted) h,
    ];
    bookmarksOf[itemId] = [
      for (final b in mergedBookmarks(
        bookmarksOf[itemId] ?? const [],
        remoteBookmarksOf.remove(itemId) ?? const [],
      ))
        if (!b.deleted) b,
    ];
    return _annotationsOf(itemId);
  }
}

/// Opens a fixture book the way the app does, but reading the file
/// synchronously: widget tests run on a fake clock, where real async file
/// reads never finish. Comics and EPUBs are the real thing; a PDF needs
/// PDFium (the integration tests cover it), so here it is a blank 5-page
/// stand-in.
Future<BookDocument> openBookForTests(BookSource source) async {
  final bytes = switch (source) {
    BookFile(:final path) => File(path).readAsBytesSync(),
    BookBytes(:final bytes) => bytes,
  };
  return switch (headFormat(bytes)) {
    HeadFormat.pdf => const _BlankDocument(5),
    HeadFormat.zip => zipBookDocument(readZipBook(bytes), epubSlice: null),
    HeadFormat.unknown => throw const NotReadable('this file type'),
  };
}

class _BlankDocument with FixedPages implements BookDocument {
  const _BlankDocument(this.pageCount);

  @override
  final int pageCount;

  @override
  Widget buildPage(
    int index,
    PageColors colors, {
    List<PageMark> marks = const [],
  }) => ColoredBox(
    color: const Color(0xFFFFFFFF),
    child: Center(child: Text('PDF page ${index + 1}')),
  );

  @override
  double pageAspectRatio(int index) => 2 / 3;

  @override
  Future<ui.Image> pageImage(
    int index,
    Size maxSize,
    PageColors colors, {
    List<PageMark> marks = const [],
  }) async {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawColor(const Color(0xFFFFFFFF), BlendMode.src);
    return recorder.endRecording().toImageSync(
      maxSize.width.round().clamp(1, 4096),
      maxSize.height.round().clamp(1, 4096),
    );
  }

  @override
  Future<void> dispose() async {}
}

/// A microphone that records nothing: it hands out file names, and
/// remembers what it was asked.
class FakeNoteRecorder implements NoteRecorder {
  FakeNoteRecorder(this.dir);

  /// Where the notes go (TestApp.voiceNotes).
  final Directory dir;

  /// Thrown by [start] when set (no microphone, no permission).
  RecordingFailed? failure;

  /// How long each recording is said to be.
  Duration length = const Duration(seconds: 7);

  var _count = 0;
  bool recording = false;
  final saved = <String>[];
  final cancelled = <String>[];
  String? _current;

  @override
  Future<String> start() async {
    if (failure case final f?) throw f;
    recording = true;
    final name = _current = 'voice-${++_count}.wav';
    // A file there, as a recording leaves one, to see it deleted.
    File('${dir.path}/$name').writeAsBytesSync(const [0]);
    return name;
  }

  @override
  Future<Duration> stop() async {
    recording = false;
    saved.add(_current!);
    return length;
  }

  @override
  Future<void> cancel() async {
    recording = false;
    cancelled.add(_current!);
  }
}

/// Plays nothing; says what is playing until [stop] or [finish].
class FakeNotePlayer implements NotePlayer {
  final _playing = ValueNotifier<String?>(null);

  /// Every note played (its name), in order.
  final played = <String>[];

  @override
  ValueListenable<String?> get playing => _playing;

  @override
  Future<void> play(String name) async {
    played.add(name);
    _playing.value = name;
  }

  @override
  Future<void> stop() async => _playing.value = null;

  /// The note plays to its end.
  void finish() => _playing.value = null;
}

/// Every reader face ready at once, without reading the assets: widget
/// tests draw every family in the test font anyway.
class LoadedReaderFonts extends ReaderFonts {
  final asked = <String>[];

  @override
  Future<void> load(String family) {
    asked.add(family);
    return Future.value();
  }
}

/// Page sounds that play nothing and remember what was asked.
class FakePageSounds implements PageSounds {
  bool warm = false;

  /// Every speed the rubbing was given, in order.
  final rubs = <double>[];
  bool rubbing = false;
  int turns = 0;

  @override
  void warmUp() => warm = true;

  @override
  void rub(double speed) {
    rubs.add(speed);
    rubbing = true;
  }

  @override
  void stopRubbing() => rubbing = false;

  @override
  void turn() => turns++;
}

/// A window that only remembers what it was asked.
class FakeAppWindow implements AppWindow {
  bool _fullScreen = false;

  @override
  bool get isFullScreen => _fullScreen;

  @override
  set isFullScreen(bool value) {
    if (value == _fullScreen) return;
    _fullScreen = value;
    _changes.add(value);
  }

  final _changes = StreamController<bool>.broadcast(sync: true);

  @override
  Stream<bool> get fullScreenChanges => _changes.stream;

  /// Leaves full screen without the app, as Esc does in a browser.
  void leaveByItself() => isFullScreen = false;

  @override
  ScreenHold hold = ScreenHold.free;
  @override
  bool staysOn = false;
}

/// A floating window that floats when asked, and the system (Android)
/// that the tests drive with [happen].
class FakeFloatingWindow implements FloatingWindow {
  /// The phone has picture in picture (a desktop always floats).
  bool canFloat = true;

  /// As Android: full screen stays, the system floats it by itself (Home)
  /// and closes it (its X).
  bool android = false;

  bool floating = false;
  double? aspectRatio;
  FloatingOffer? offered;

  /// Times the window was dragged.
  int drags = 0;

  final _events = StreamController<FloatingEvent>.broadcast();

  @override
  Future<bool> supported() async => canFloat;

  @override
  bool get leavesFullScreen => !android;

  @override
  Future<bool> enter(double aspectRatio) async {
    if (!canFloat) return false;
    this.aspectRatio = aspectRatio;
    happen(FloatingEvent.entered);
    return true;
  }

  @override
  Future<void> leave() async {
    if (!floating) return;
    // Android sends the app to the background: as closing it.
    happen(android ? FloatingEvent.closed : FloatingEvent.expanded);
  }

  @override
  void offer(FloatingOffer? offer) => offered = offer;

  @override
  void startDragging() => drags++;

  @override
  Stream<FloatingEvent> get events => _events.stream;

  /// What the system (or the user, on its window) does.
  void happen(FloatingEvent event) {
    switch (event) {
      case FloatingEvent.entered:
        floating = true;
      case FloatingEvent.expanded || FloatingEvent.closed:
        floating = false;
      case _:
    }
    _events.add(event);
  }

  @override
  void dispose() {}
}

/// A phone's media volume and window brightness, 0..1. [brightness] null:
/// the window follows the screen's, [screenBrightness].
class FakeDeviceLevels implements DeviceLevels {
  double volumeLevel = 0.5;
  double screenBrightness = 0.5;
  double? brightnessLevel;

  @override
  Future<double?> volume() async => volumeLevel;
  @override
  Future<void> setVolume(double level) async => volumeLevel = level;
  @override
  Future<double?> brightness() async => brightnessLevel ?? screenBrightness;
  @override
  Future<void> setBrightness(double level) async => brightnessLevel = level;
  @override
  Future<void> resetBrightness() async => brightnessLevel = null;

  /// The volume keys held by the app (the player locked).
  bool volumeKeysHeld = false;
  @override
  Future<void> holdVolumeKeys({required bool hold}) async =>
      volumeKeysHeld = hold;
}

/// The phone's sound, which tests take away and give back with [happen].
class FakeAudioFocus implements AudioFocus {
  final _events = StreamController<AudioFocusEvent>.broadcast();

  /// Refuses, as during a call.
  bool refuses = false;

  /// Who has it.
  Object? owner;

  void happen(AudioFocusEvent event) => _events.add(event);

  @override
  Stream<AudioFocusEvent> get events => _events.stream;

  @override
  Future<bool> request(Object owner) async {
    if (refuses) return false;
    this.owner = owner;
    return true;
  }

  @override
  Future<void> release(Object owner) async {
    if (identical(this.owner, owner)) this.owner = null;
  }
}

/// The phone's media notification: what it shows, null while it is gone.
class FakeMediaControls implements MediaControls {
  MediaCommands? commands;
  NowPlaying? item;
  PlayingState? state;

  @override
  void show(MediaCommands commands, NowPlaying item, PlayingState state) {
    this.commands = commands;
    this.item = item;
    this.state = state;
  }

  @override
  void clear(MediaCommands commands) {
    if (!identical(this.commands, commands)) return;
    this.commands = null;
    item = null;
    state = null;
  }
}

/// The app's texts in English, the language the tests run in: to find
/// a text the app shows (`find.text(failure.describe(en))`).
final en = lookupAppLocalizations(const Locale('en'));

/// The app with fake server/auth repositories and an in-memory keyring.
class TestApp {
  /// [theme]: the built-in theme the app opens with. Lanterna by default:
  /// the screens' tests use its plain layout (an app bar, the libraries
  /// row); Prime, the app's default, has the floating top bar and the
  /// carousel, in scenarios of their own (test/scenarios/browse/prime.feature).
  ///
  /// [asInstalled]: the app's own default language (Brazilian Portuguese)
  /// instead of the English the tests are written in.
  TestApp({
    MemoryKeyValueStore? store,
    String theme = 'builtin:lanterna.json',
    this.asInstalled = false,
  }) : store = store ?? MemoryKeyValueStore() {
    appFiles.values['appearance'] = '{"chosenTheme":"$theme"}';
  }

  final MemoryKeyValueStore store;
  final bool asInstalled;

  /// The reader's preferences and bookmarks file store.
  final readerStore = MemoryKeyValueStore();

  /// The app's own files (the appearance).
  final appFiles = MemoryKeyValueStore();

  /// The user's themes folder.
  final userThemes = MemoryUserThemes();

  /// Folders the app asked the desktop to open, in order.
  final openedFolders = <String>[];

  /// Links the app asked the browser to open, in order.
  final openedLinks = <String>[];

  /// Whether there is a browser to open them.
  bool hasBrowser = true;
  final servers = FakeServerRepository();
  final auth = FakeAuthRepository();
  final library = FakeLibraryRepository();
  late final playback = FakePlaybackRepository()..onPosition = _placeSet;
  late final watch = FakeWatchServer(this);
  final window = FakeAppWindow();
  final floating = FakeFloatingWindow();
  final levels = FakeDeviceLevels();
  final audioFocus = FakeAudioFocus();
  final mediaControls = FakeMediaControls();
  final settings = FakeSettingsRepository();

  /// What was downloaded: it stays when the app is pumped again.
  final downloads = MemoryDownloadStore();
  late final downloadEngine = FakeDownloadEngine(downloads);
  final downloadSource = FakeDownloadSource();
  final books = FakeBookRepository();
  late final noteRecorder = FakeNoteRecorder(voiceNotes);
  final notePlayer = FakeNotePlayer();
  final pageSounds = FakePageSounds();

  /// Whether the reader offers the page sound (off in the app for now).
  bool pageSoundsAvailable = false;

  /// Where voice notes go: the app deletes them from here.
  final voiceNotes = Directory.systemTemp.createTempSync('voice-notes-');

  /// What the connection check answers while the app thinks the server
  /// is down.
  bool serverUp = true;

  /// Where the connection check finds the server when it is up: another of
  /// its addresses. Null: the one in use.
  ServerInfo? serverMovedTo;

  /// Every connection check, by the URL in use.
  final pings = <String>[];

  /// What a place cleared by hand took off Continue watching, by id: where
  /// it was in the list, and the item.
  final _leftResume = <String, (int, BaseItemDto)>{};

  /// As the server lists Continue watching: what has a place kept. Cleared
  /// by hand, the item leaves the list; set again, it comes back.
  void _placeSet(String itemId, Duration position) {
    final items = library.resumeItems;
    if (position == Duration.zero) {
      final at = items.indexWhere((i) => i.id == itemId);
      if (at < 0) return;
      _leftResume[itemId] = (at, items[at]);
      library.resumeItems = [...items]..removeAt(at);
    } else if (_leftResume.remove(itemId) case (final at, final item)) {
      library.resumeItems = [...items]
        ..insert(math.min(at, items.length), item);
    }
  }

  /// The app's provider container, once pumped.
  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(LighthouseApp)));

  /// Every engine the app made, last one = current playback.
  final engines = <FakePlayerEngine>[];

  /// What the engines made from now on throw when asked to open a stream.
  Object? engineOpenError;
  FakePlayerEngine get engine => engines.last;

  /// Starts as if [testSession] was stored by an earlier run.
  void signIn() =>
      store.values[SessionStore.sessionKey] = jsonEncode(testSession.toJson());

  /// Prefilled on the connect screen (empty, as in a normal build).
  String defaultServerAddress = '';

  /// The server the page says served it (the Jellyfin plugin); null, a
  /// page served some other way or no browser at all.
  String? pageServer;

  List<Override> get overrides => [
    // The tests' texts are English.
    if (!asInstalled) defaultLanguageProvider.overrideWithValue(AppLanguage.en),
    keyValueStoreProvider.overrideWithValue(store),
    readerStoreProvider.overrideWithValue(readerStore),
    appFilesStoreProvider.overrideWithValue(appFiles),
    builtInThemesProvider.overrideWithValue(builtInThemesForTests),
    userThemeSourceProvider.overrideWithValue(userThemes),
    folderOpenerProvider.overrideWithValue(
      (path) async => openedFolders.add(path),
    ),
    linkOpenerProvider.overrideWithValue((link) async {
      if (hasBrowser) openedLinks.add('$link');
      return hasBrowser;
    }),
    serverRepositoryProvider.overrideWithValue(servers),
    authRepositoryProvider.overrideWithValue(auth),
    serverLibraryProvider.overrideWithValue(library),
    watchServerProvider.overrideWith(
      (ref) => ref.watch(downloadsOwnerProvider) == null ? null : watch,
    ),
    playbackRepositoryProvider.overrideWithValue(playback),
    networkProbeProvider.overrideWithValue(network),
    appWindowProvider.overrideWithValue(window),
    floatingWindowProvider.overrideWithValue(floating),
    deviceLevelsProvider.overrideWithValue(levels),
    audioFocusProvider.overrideWithValue(audioFocus),
    mediaControlsProvider.overrideWithValue(mediaControls),
    settingsRepositoryProvider.overrideWithValue(settings),
    downloadsSupportedProvider.overrideWithValue(true),
    wifiRuleProvider.overrideWith((ref) => device?.input == InputKind.touch),
    downloadStoreProvider.overrideWith(
      (ref) => ref.watch(downloadsOwnerProvider) == null ? null : downloads,
    ),
    downloadEngineProvider.overrideWithValue(downloadEngine),
    downloadSourceProvider.overrideWith(
      (ref) =>
          ref.watch(downloadsOwnerProvider) == null ? null : downloadSource,
    ),
    bookRepositoryProvider.overrideWithValue(books),
    bookOpenerProvider.overrideWithValue(openBookForTests),
    readerFontsProvider.overrideWithValue(LoadedReaderFonts()),
    noteRecorderProvider.overrideWithValue(noteRecorder),
    notePlayerProvider.overrideWithValue(notePlayer),
    pageSoundsProvider.overrideWithValue(pageSounds),
    pageSoundsAvailableProvider.overrideWith((_) => pageSoundsAvailable),
    voiceNotesDirectoryProvider.overrideWith((_) async => voiceNotes),
    serverLocatorProvider.overrideWithValue((server) async {
      pings.add(server.url);
      return serverUp ? serverMovedTo ?? server : null;
    }),
    playerEngineFactoryProvider.overrideWithValue(() {
      final engine = FakePlayerEngine()..openError = engineOpenError;
      engines.add(engine);
      return engine;
    }),
    defaultServerAddressProvider.overrideWithValue(defaultServerAddress),
    pageServerProvider.overrideWithValue(pageServer),
    televisionProvider.overrideWithValue(television),
    microphoneProvider.overrideWithValue(microphone),
    quoteSharerProvider.overrideWithValue(quoteSharer),
    tizenTvProvider.overrideWithValue(tizen),
  ];

  ProviderContainer container() =>
      ProviderContainer.test(overrides: overrides, retry: noAutomaticRetry);

  /// The network to the server.
  final network = FakeNetworkProbe();

  /// Whether the app runs on a TV ([useTv]): a remote drives it.
  bool television = false;

  /// Whether the device has a microphone (a TV, as most, has none).
  bool microphone = true;

  /// Takes the quote cards shared or saved, instead of the system.
  final quoteSharer = FakeQuoteSharer();

  /// The Samsung TV the app runs on ([TestDevice.samsungTv]), or null.
  FakeTizenTv? tizen;

  /// The device [open] opens on, once a scenario's `the app runs on a
  /// {'phone'}` has set one ([runOn]); null, the desktop.
  TestDevice? device;

  /// Makes [open] open on [device], in Prime: the phone and TV layouts are
  /// made for it only.
  void runOn(TestDevice device) {
    this.device = device;
    television = device.input == InputKind.remote;
    microphone = !television;
    tizen = device.samsung ? FakeTizenTv() : null;
    // Android, and the Samsung TV's browser: a share sheet.
    quoteSharer.kind = QuoteShareKind.share;
    floating.android = true;
    appFiles.values['appearance'] = '{"chosenTheme":"$prime"}';
  }

  /// Signed in, at [location], in a [window] of that size from the start
  /// (a desktop one by default), or on the [device] when there is one.
  Future<void> open(
    WidgetTester tester,
    String location, {
    Size window = TestWindows.desktop,
  }) async {
    if (device case final device?) {
      if (device.input == InputKind.remote) {
        useTv(tester, samsung: device.samsung);
      } else {
        usePhone(tester, sideways: device.sideways);
      }
      window = device.window;
    }
    useWindow(tester, window);
    signIn();
    await pump(tester);
    ProviderScope.containerOf(tester.element(find.byType(LighthouseApp)))
        .read(routerProvider)
        .go(location);
    await tester.pumpAndSettle();
  }

  /// [open] on an Android phone ([usePhone]). The phone layout is made for
  /// Prime only, so build the app with `TestApp(theme: TestApp.prime)`.
  Future<void> openOnPhone(
    WidgetTester tester,
    String location, {
    bool sideways = false,
    double textScale = 1,
  }) async {
    final size = sideways ? TestWindows.phoneSideways : TestWindows.phone;
    usePhone(tester, sideways: sideways, textScale: textScale);
    await open(tester, location, window: size);
  }

  /// [open] on an Android TV ([useTv]). The TV layout is made for Prime only,
  /// so build the app with `TestApp(theme: TestApp.prime)`.
  Future<void> openOnTv(WidgetTester tester, String location) async {
    television = true;
    microphone = false;
    useTv(tester);
    await open(tester, location, window: TestWindows.tv);
  }

  /// Prime, the app's default theme and the only one with a phone layout.
  static const prime = 'builtin:prime.json';

  /// Pumps a fresh app (new providers, same store): what a restart does.
  Future<void> pump(WidgetTester tester) async {
    // As on the desktop the app runs on (flutter_test defaults to Android,
    // which would make it a touch app); usePhone picks Android first.
    if (debugDefaultTargetPlatformOverride == null) {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
    }
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: overrides,
        retry: noAutomaticRetry,
        child: const LighthouseApp(),
      ),
    );
    await tester.pumpAndSettle();
  }
}

/// Window sizes for layout tests, one per WindowSize class that matters
/// (the default test window, 800×600, is a medium one).
abstract final class TestWindows {
  /// A phone upright (compact).
  static const phone = Size(360, 800);

  /// A phone on its side: short, and medium wide.
  static const phoneSideways = Size(800, 360);

  /// A tablet upright (medium).
  static const tablet = Size(700, 1000);

  /// A desktop window (large), tall enough for every home row.
  static const desktop = Size(1600, 1200);

  /// A 1080p TV: Android gives it 960×540 dp (expanded, like a desktop).
  static const tv = Size(960, 540);
}

/// The test's window is [size] (logical pixels), until the test ends.
void useWindow(WidgetTester tester, Size size) {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// The Android devices the scenarios run the app on ([TestApp.runOn]), by
/// the name a step gives them.
enum TestDevice {
  phone('phone', TestWindows.phone),
  phoneSideways('phone on its side', TestWindows.phoneSideways, sideways: true),

  /// Wide enough for the desktop's top bar, with its search field.
  tabletSideways('tablet on its side', Size(1280, 800)),

  /// Driven by its remote ([useTv]).
  tv('TV', TestWindows.tv, input: InputKind.remote),

  /// The web app in a Tizen app ([TestApp.tizen]), driven by its remote:
  /// its Back is a key, not Android's route pop (`pressOnTheRemote`).
  samsungTv(
    'Samsung TV',
    TestWindows.tv,
    input: InputKind.remote,
    samsung: true,
  );

  const TestDevice(
    this.called,
    this.window, {
    this.sideways = false,
    this.input = InputKind.touch,
    this.samsung = false,
  });

  /// The device a step names: 'phone', 'phone on its side'...
  factory TestDevice.called(String name) =>
      values.firstWhere((d) => d.called == name);

  final String called;
  final Size window;

  /// Touch, or a TV's remote.
  final InputKind input;

  /// Held sideways: the camera's notch is on the left ([PhoneInsets]).
  final bool sideways;

  /// A Samsung TV (Tizen) rather than an Android one.
  final bool samsung;
}

/// A Samsung TV ([TestDevice.samsungTv]) that counts how often the app
/// closed itself.
class FakeTizenTv implements TizenTv {
  int exits = 0;

  @override
  void exit() => exits++;
}

/// What a phone's system takes from the window, in [TestPhone]: the
/// status bar above and the gesture bar below when upright; on its side, the
/// camera's notch on the left as well.
abstract final class PhoneInsets {
  static const upright = FakeViewPadding(top: 32, bottom: 24);
  static const sideways = FakeViewPadding(left: 32, bottom: 24);
}

/// The test runs as on an Android phone, until it ends: the window of
/// [TestWindows.phone] (or [TestWindows.phoneSideways]) with the system's
/// bars and notch ([PhoneInsets]), touch input (the Android platform), and
/// the user's font size ([textScale], 1.3 for a common large setting).
void usePhone(
  WidgetTester tester, {
  bool sideways = false,
  double textScale = 1,
}) {
  useWindow(tester, sideways ? TestWindows.phoneSideways : TestWindows.phone);
  final insets = sideways ? PhoneInsets.sideways : PhoneInsets.upright;
  tester.view
    ..padding = insets
    ..viewPadding = insets;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  debugDefaultTargetPlatformOverride = TargetPlatform.android;
  addTearDown(() => debugDefaultTargetPlatformOverride = null);
}

/// The test runs as on an Android TV, until it ends: the window of
/// [TestWindows.tv], with nothing of it taken by the system (the app keeps
/// its own overscan margin, [tvOverscan]), and Android. The remote comes
/// from [TestApp.television] ([TestApp.openOnTv], [TestApp.runOn]).
/// On a Samsung TV ([samsung]) Flutter's web engine finds Linux in the TV's
/// browser.
void useTv(WidgetTester tester, {bool samsung = false}) {
  useWindow(tester, TestWindows.tv);
  debugDefaultTargetPlatformOverride = samsung
      ? TargetPlatform.linux
      : TargetPlatform.android;
  addTearDown(() => debugDefaultTargetPlatformOverride = null);
}

/// A 1600×1200 window instead of the 800×600 default, so whole screens
/// (every home row) are laid out without scrolling.
void useDesktopWindow(WidgetTester tester) =>
    useWindow(tester, TestWindows.desktop);

/// The app's built-in themes, read from assets/themes/ at once (widget
/// tests run on a fake clock, where the asset bundle's reads never end).
final builtInThemesForTests = [
  for (final file
      in Directory('assets/themes').listSync().whereType<File>().toList()
        ..sort((a, b) => a.path.compareTo(b.path)))
    if (file.path.endsWith('.json'))
      ThemeFile(
        id: 'builtin:${file.uri.pathSegments.last}',
        path: 'assets/themes/${file.uri.pathSegments.last}',
        source: file.readAsStringSync(),
      ),
];

/// Keeps the quote cards [sent], instead of sharing or saving them.
class FakeQuoteSharer implements QuoteSharer {
  @override
  QuoteShareKind kind = QuoteShareKind.save;

  /// The folder a saved card is said to be in.
  String folder = '/home/reader/Pictures/Lighthouse';

  final sent = <({Uint8List png, String name, String text})>[];

  @override
  Future<String?> send({
    required Uint8List png,
    required String name,
    required String text,
  }) async {
    sent.add((png: png, name: name, text: text));
    return kind == QuoteShareKind.save ? folder : null;
  }
}
