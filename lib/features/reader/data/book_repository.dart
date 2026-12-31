import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../api/annotations.dart';
import '../../../api/books.dart';
import '../../../api/client_info.dart';
import '../../../api/http_adapter.dart';
import '../../../api/models/base_item_dto.dart';
import '../../../api/playback.dart';
import '../../../core/browser.dart';
import '../../../core/failure.dart';
import '../../../core/log.dart';
import '../../../core/platform.dart';
import '../../../core/storage.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/data/session.dart';
import '../../auth/data/session_client.dart';
import '../../server/application/connection_controller.dart';
import 'book_source.dart';
import 'bookmark.dart';
import 'highlight.dart';

/// A book's bookmarks and highlights, each in the book's order.
typedef BookAnnotations = ({
  List<Bookmark> bookmarks,
  List<Highlight> highlights,
});

/// Books for the reader: their files (downloaded once, then read from a
/// local cache) and the user's place in them, kept on the server.
abstract interface class BookRepository {
  /// The book, downloading it the first time (then kept on this device).
  Future<BookSource> source(BaseItemDto book);

  /// Saves where the user is (see reading_position.dart for the scale).
  Future<void> savePosition(String itemId, int positionTicks);

  /// Marks the book read or not.
  Future<void> setRead(String itemId, {required bool read});

  /// The user's bookmarks in the book, in order, as this device has them
  /// (the server is not asked: [syncAnnotations]). Offered with or without
  /// the Lighthouse plugin: without, they stay on this device.
  Future<List<Bookmark>> bookmarks(String itemId);

  /// Saves [added] and removes the bookmarks whose ids are in [removed], on
  /// this device; then sends them to the server (as [syncAnnotations]).
  /// The book's annotations after, with what other devices saved when the
  /// server could be asked.
  Future<BookAnnotations> updateBookmarks(
    String itemId, {
    List<Bookmark> added = const [],
    List<String> removed = const [],
  });

  /// The user's highlights and notes in the book, in the book's order, as
  /// this device has them (the server is not asked: [syncAnnotations]).
  Future<List<Highlight>> highlights(String itemId);

  /// Saves [changed] (new or edited highlights) and removes the ones whose
  /// ids are in [removed], as [updateBookmarks] does.
  Future<BookAnnotations> updateHighlights(
    String itemId, {
    List<Highlight> changed = const [],
    List<String> removed = const [],
  });

  /// Brings this device's bookmarks and highlights and the server's
  /// together, when the server has the Lighthouse plugin: the book's
  /// annotations after. Null when it could not be asked (no plugin, away):
  /// this device's stand, and go with the next try.
  Future<BookAnnotations?> syncAnnotations(String itemId);

  /// Whether the server keeps highlights (the Lighthouse plugin answers
  /// there), as last found: remembered on this device per server, so it
  /// holds while the server is away. False until a sync finds out. The
  /// reader offers highlights and notes only then.
  Future<bool> highlightsKept();
}

/// The reader's own files (preferences, bookmarks): small, not secret, in
/// the app's data directory.
final readerStoreProvider = Provider<KeyValueStore>(
  (_) => onWeb
      ? browserStore('reader/')
      : FileKeyValueStore(
          () async => Directory(
            '${(await getApplicationSupportDirectory()).path}/reader',
          ),
        ),
);

/// Where downloaded books are kept: the app's cache directory.
final bookCacheDirectoryProvider = FutureProvider<Directory>(
  (_) async =>
      Directory('${(await getApplicationCacheDirectory()).path}/books'),
);

final bookRepositoryProvider = Provider<BookRepository>((ref) {
  final session = ref.watch(
    authControllerProvider.select((auth) => auth.value?.session),
  );
  if (session == null) return const SignedOutBookRepository();
  // Read now, not when a call finishes (see library_repository.dart).
  final client = ref.read(clientInfoProvider.future);
  final auth = ref.read(authControllerProvider.notifier);
  final connection = ref.read(connectionProvider.notifier);
  if (onWeb) {
    return BrowserBookRepository(
      session,
      () => client,
      browserBlobs('books'),
      ref.read(readerStoreProvider),
      onUnauthorized: auth.sessionExpired,
      onReachability: connection.report,
      adapter: ref.read(httpAdapterProvider),
    );
  }
  final cache = ref.read(bookCacheDirectoryProvider.future);
  return JellyfinBookRepository(
    session,
    () => client,
    () => cache,
    ref.read(readerStoreProvider),
    onUnauthorized: auth.sessionExpired,
    onReachability: connection.report,
    adapter: ref.read(httpAdapterProvider),
  );
});

class JellyfinBookRepository implements BookRepository {
  JellyfinBookRepository(
    Session session,
    Future<ClientInfo> Function() client,
    this._cache,
    this._store, {
    required void Function() onUnauthorized,
    ReachabilityListener? onReachability,
    HttpClientAdapter? adapter,
    this.cacheLimit = defaultCacheLimit,
  }) : _client = SessionClient(
         session,
         client,
         onUnauthorized: onUnauthorized,
         onReachability: onReachability,
         adapter: adapter,
       );

  final SessionClient _client;
  final Future<Directory> Function() _cache;
  final KeyValueStore _store;

  /// The most the downloaded books may take, in bytes: past it, the ones
  /// opened longest ago go (they download again when opened).
  final int cacheLimit;
  static const defaultCacheLimit = 2 * 1024 * 1024 * 1024;

  /// Downloads under way, by the book's cache path. The reader can close
  /// while a book downloads (the download goes on) and open it again: the
  /// second request waits for the first instead of starting another.
  final _downloads = <String, Future<File>>{};

  /// Names this download's temporary file apart from any other's.
  int _downloadCount = 0;

  @override
  Future<BookSource> source(BaseItemDto book) async =>
      BookFile((await file(book)).path);

  /// The book's file in the cache, downloading it the first time.
  Future<File> file(BaseItemDto book) async {
    final dir = await _cache();
    await dir.create(recursive: true);
    final file = bookCacheFile(dir, _client.session.server.id, book.id);
    if (file.existsSync() && file.lengthSync() > 0) {
      _markUsed(file);
    } else {
      await (_downloads[file.path] ??= _download(book, file).whenComplete(() {
        // A block, not `=>`: remove() returns this very future, and
        // whenComplete would wait for it, forever.
        _downloads.remove(file.path);
      }));
    }
    await _trim(dir, keep: file);
    return file;
  }

  /// Opened now: the last to go when the cache is trimmed. The file's
  /// modification time says so (access times are often not kept).
  void _markUsed(File file) {
    try {
      file.setLastModifiedSync(DateTime.now());
    } on FileSystemException catch (e) {
      log.warning('reader', 'cache: cannot mark a book used', e);
    }
  }

  /// Keeps the books within [cacheLimit] (see [booksToEvict]); [keep] is
  /// the one being opened.
  Future<void> _trim(Directory dir, {required File keep}) async {
    final books = <CachedBook>[];
    try {
      await for (final entry in dir.list()) {
        // Temporary files are downloads under way (or their leftovers,
        // which _removeLeftovers clears).
        if (entry is! File || entry.path.endsWith(_partSuffix)) continue;
        final stat = entry.statSync();
        books.add((path: entry.path, size: stat.size, used: stat.modified));
      }
    } on FileSystemException catch (e) {
      log.warning('reader', 'cache: cannot list the books', e);
      return;
    }
    for (final path in booksToEvict(books, cacheLimit, keep: keep.path)) {
      try {
        await File(path).delete();
        log.info('reader', 'cache: removed a book opened long ago');
      } on FileSystemException catch (e) {
        log.warning('reader', 'cache: cannot remove a book', e);
      }
    }
  }

  /// Downloads [book] beside [file], then renames it: an interrupted
  /// download never leaves half a book behind, and the temporary name is
  /// this download's own, so no other one (another run of the app) ever
  /// writes into it.
  Future<File> _download(BaseItemDto book, File file) async {
    await _removeLeftovers(file);
    final part = File('${file.path}.$pid-${_downloadCount++}$_partSuffix');
    try {
      await _client.call((api) => api.downloadItem(book.id, part.path));
      await part.rename(file.path);
    } finally {
      if (part.existsSync()) await part.delete();
    }
    return file;
  }

  static const _partSuffix = '.part';

  /// Temporary files of [file] left by a run that was killed mid-download.
  /// One written to in the last minute may be another app's download under
  /// way: left alone.
  Future<void> _removeLeftovers(File file) async {
    final name = file.uri.pathSegments.last;
    final stale = DateTime.now().subtract(const Duration(minutes: 1));
    await for (final entry in file.parent.list()) {
      final other = entry.uri.pathSegments.last;
      if (entry is File &&
          other.startsWith('$name.') &&
          other.endsWith(_partSuffix)) {
        try {
          if (entry.statSync().modified.isBefore(stale)) await entry.delete();
        } on FileSystemException {
          // Gone already, or not ours to delete: the download goes on.
        }
      }
    }
  }

  @override
  Future<void> savePosition(String itemId, int positionTicks) => _client.call(
    (api) => api.setPosition(
      _client.userId,
      itemId,
      positionTicks,
      at: DateTime.now(),
    ),
  );

  @override
  Future<void> setRead(String itemId, {required bool read}) => _client.call(
    (api) => read
        ? api.markPlayed(_client.userId, itemId)
        : api.markUnplayed(_client.userId, itemId),
  );

  /// One file per server, user and book: each user's are their own,
  /// and go to their own account on the server.
  String _annotationsKey(String itemId) =>
      'annotations-${base64Url.encode(utf8.encode('${_client.session.server.id}\n${_client.userId}\n$itemId'))}';

  /// Where an older app kept highlights: per server and book only.
  String _legacyHighlightsKey(String itemId) =>
      'highlights-${base64Url.encode(utf8.encode('${_client.session.server.id}\n$itemId'))}';

  /// Where an older app kept bookmarks, as bare fractions: per server and
  /// book only.
  String _legacyBookmarksKey(String itemId) =>
      'bookmarks-${base64Url.encode(utf8.encode('${_client.session.server.id}\n$itemId'))}';

  /// One change to a book's annotations at a time (a read, a save, a
  /// sync), by book: each starts from what the last one left.
  final _annotationLocks = <String, Future<void>>{};

  /// Set once the server answers 404: it has no Lighthouse plugin (asked
  /// again in the next session).
  bool _noAnnotations = false;

  /// What [highlightsKept] last found, once read or found this session.
  bool? _kept;

  /// Per server: whether the plugin answers is the server's, not a user's.
  String get _keptKey =>
      'annotations-server-${base64Url.encode(utf8.encode(_client.session.server.id))}';

  @override
  Future<bool> highlightsKept() async =>
      _kept ??= await _store.read(_keptKey) == 'true';

  /// Remembers whether the plugin answered; a failure to write leaves the
  /// last answer, which the next sync corrects.
  Future<void> _rememberKept(bool kept) async {
    if (_kept == kept) return;
    _kept = kept;
    try {
      await _store.write(_keptKey, '$kept');
    } on Failure catch (e) {
      log.warning('reader', 'could not remember the Lighthouse plugin', e);
    }
  }

  Future<T> _locked<T>(String itemId, Future<T> Function() run) {
    final result = (_annotationLocks[itemId] ?? Future<void>.value()).then(
      (_) => run(),
    );
    final done = result.then<void>((_) {}, onError: (_) {});
    _annotationLocks[itemId] = done;
    unawaited(
      done.then((_) {
        if (identical(_annotationLocks[itemId], done)) {
          _annotationLocks.remove(itemId);
        }
      }),
    );
    return result;
  }

  @override
  Future<List<Bookmark>> bookmarks(String itemId) => _locked(
    itemId,
    () async => _shown(await _localAnnotations(itemId)).bookmarks,
  );

  @override
  Future<List<Highlight>> highlights(String itemId) => _locked(
    itemId,
    () async => _shown(await _localAnnotations(itemId)).highlights,
  );

  /// Now, or just after [before] when that is later: a change always
  /// comes after the version it changes, even when that came from a
  /// device whose clock runs ahead (else this change would lose to it).
  static DateTime _after(DateTime? before) {
    final now = DateTime.now().toUtc();
    final after = before?.add(const Duration(milliseconds: 1));
    return after != null && after.isAfter(now) ? after : now;
  }

  @override
  Future<BookAnnotations> updateBookmarks(
    String itemId, {
    List<Bookmark> added = const [],
    List<String> removed = const [],
  }) => _update(itemId, (all) {
    final byId = {for (final b in all.bookmarks) b.id: b};
    for (final b in added) {
      byId[b.id] = b.copyWith(updated: _after(byId[b.id]?.updated));
    }
    for (final id in removed) {
      final b = byId[id];
      if (b != null && !b.deleted) byId[id] = b.removedAt(_after(b.updated));
    }
    return (
      bookmarks: byId.values.toList()..sort(byPosition),
      highlights: all.highlights,
    );
  });

  @override
  Future<BookAnnotations> updateHighlights(
    String itemId, {
    List<Highlight> changed = const [],
    List<String> removed = const [],
  }) => _update(itemId, (all) {
    final byId = {for (final h in all.highlights) h.id: h};
    for (final edit in changed.map((h) => h.withId())) {
      byId[edit.id] = edit.copyWith(updated: _after(byId[edit.id]?.updated));
    }
    for (final id in removed) {
      final h = byId[id];
      if (h != null && !h.deleted) byId[id] = h.removedAt(_after(h.updated));
    }
    return (
      bookmarks: all.bookmarks,
      highlights: byId.values.toList()..sort(byPlace),
    );
  });

  /// Changes this device's annotations of the book with [change], saves
  /// them, then syncs: what the reader shows after.
  Future<BookAnnotations> _update(
    String itemId,
    BookAnnotations Function(BookAnnotations all) change,
  ) => _locked(itemId, () async {
    final all = change(await _localAnnotations(itemId));
    await _saveLocalAnnotations(itemId, all);
    return _shown(await _sync(itemId, all) ?? all);
  });

  @override
  Future<BookAnnotations?> syncAnnotations(String itemId) =>
      _locked(itemId, () async {
        final synced = await _sync(itemId, await _localAnnotations(itemId));
        return synced == null ? null : _shown(synced);
      });

  /// What the reader shows: not the removed ones.
  static BookAnnotations _shown(BookAnnotations all) => (
    bookmarks: [
      for (final b in all.bookmarks)
        if (!b.deleted) b,
    ],
    highlights: [
      for (final h in all.highlights)
        if (!h.deleted) h,
    ],
  );

  static List<Highlight> _parseHighlights(Object? json) => json is List
      ? ([
          for (final value in json)
            if (Highlight.fromJson(value) case final h?) h.withId(),
        ]..sort(byPlace))
      : const [];

  static List<Bookmark> _parseBookmarks(Object? json) => json is List
      ? ([for (final value in json) ?Bookmark.fromJson(value)]
          ..sort(byPosition))
      : const [];

  static BookAnnotations _parse(Map<String, dynamic> json) => (
    bookmarks: _parseBookmarks(json['bookmarks']),
    highlights: _parseHighlights(json['highlights']),
  );

  /// All of the book's annotations on this device, the removed ones too.
  Future<BookAnnotations> _localAnnotations(String itemId) async {
    final raw = await _store.read(_annotationsKey(itemId));
    var all = (bookmarks: const <Bookmark>[], highlights: const <Highlight>[]);
    if (raw != null) {
      try {
        all = _parse(jsonDecode(raw) as Map<String, dynamic>);
      } on Object catch (e) {
        log.warning('reader', 'annotations of $itemId unreadable', e);
      }
    }
    // An older app's files: given ids and moved to this user's, whoever
    // made them (it kept no user), to be sent with the next sync.
    final legacyHighlights = raw == null
        ? await _store.read(_legacyHighlightsKey(itemId))
        : null;
    final legacyBookmarks = await _store.read(_legacyBookmarksKey(itemId));
    if (legacyHighlights == null && legacyBookmarks == null) return all;
    var highlights = all.highlights;
    var bookmarks = all.bookmarks;
    try {
      if (legacyHighlights != null) {
        highlights = _parseHighlights(jsonDecode(legacyHighlights));
      }
      if (legacyBookmarks != null) {
        bookmarks = [
          ...bookmarks,
          for (final value in jsonDecode(legacyBookmarks) as List<dynamic>)
            if (value is num && value >= 0 && value <= 1)
              Bookmark.at(value.toDouble()),
        ]..sort(byPosition);
      }
    } on Object catch (e) {
      log.warning('reader', 'old annotations of $itemId unreadable', e);
    }
    all = (bookmarks: bookmarks, highlights: highlights);
    await _saveLocalAnnotations(itemId, all);
    if (legacyHighlights != null) {
      await _store.delete(_legacyHighlightsKey(itemId));
    }
    if (legacyBookmarks != null) {
      await _store.delete(_legacyBookmarksKey(itemId));
    }
    return all;
  }

  Future<void> _saveLocalAnnotations(String itemId, BookAnnotations all) =>
      all.bookmarks.isEmpty && all.highlights.isEmpty
      ? _store.delete(_annotationsKey(itemId))
      : _store.write(
          _annotationsKey(itemId),
          jsonEncode({
            'bookmarks': all.bookmarks,
            'highlights': all.highlights,
          }),
        );

  /// What goes to the server: highlights without their voice notes.
  static Map<String, Object> _forServer(BookAnnotations all) => {
    'bookmarks': [for (final b in all.bookmarks) b.toJson()],
    'highlights': [for (final h in all.highlights) h.toJson(voice: false)],
  };

  /// Reads the server's, merges [local] in, and writes the result back
  /// when it differs, if no other device wrote in between (else again,
  /// from what that one wrote). All of the book's annotations after; null
  /// when the server could not be asked.
  Future<BookAnnotations?> _sync(String itemId, BookAnnotations local) async {
    if (_noAnnotations) return null;
    try {
      for (var attempt = 0; attempt < 3; attempt++) {
        final remote = await _client.call((api) => api.annotations(itemId));
        await _rememberKept(true);
        final theirs = _parse(remote.data);
        final merged = (
          bookmarks: mergedBookmarks(local.bookmarks, theirs.bookmarks),
          highlights: mergedHighlights(local.highlights, theirs.highlights),
        );
        final sent = jsonEncode(_forServer(merged));
        if (sent != jsonEncode(_forServer(theirs))) {
          final etag = await _client.call(
            (api) => api.putAnnotations(itemId, {
              // What a newer app keeps there besides stays.
              ...remote.data,
              ...jsonDecode(sent) as Map<String, dynamic>,
            }, etag: remote.etag),
          );
          if (etag == null) continue;
        }
        await _saveLocalAnnotations(itemId, merged);
        return merged;
      }
      log.warning('reader', 'annotations of $itemId changed under every try');
      return null;
    } on ServerError catch (e) {
      if (e.statusCode == 404) {
        _noAnnotations = true;
        await _rememberKept(false);
        log.info('reader', 'no Lighthouse plugin: annotations stay here');
      } else {
        log.warning('reader', 'annotations not synced', e);
      }
      return null;
    } on Failure catch (e) {
      log.warning('reader', 'annotations not synced', e);
      return null;
    }
  }
}

/// In a browser: books downloaded into memory and kept in [_blobs] (the
/// browser's IndexedDB), as the desktop keeps them in its cache folder:
/// the same limit, the ones opened longest ago going first. What is kept,
/// how big and when last opened is a list in the reader's store.
class BrowserBookRepository extends JellyfinBookRepository {
  BrowserBookRepository(
    Session session,
    Future<ClientInfo> Function() client,
    this._blobs,
    KeyValueStore store, {
    required super.onUnauthorized,
    super.onReachability,
    super.adapter,
    super.cacheLimit,
  }) : super(
         session,
         client,
         () => throw UnsupportedError('a browser has no files'),
         store,
       );

  final BlobStore _blobs;

  /// As the desktop's: a second open waits for the download under way.
  final _fetching = <String, Future<Uint8List>>{};

  static const _indexKey = 'book-cache';

  @override
  Future<BookSource> source(BaseItemDto book) async {
    final key = bookCacheKey(_client.session.server.id, book.id);
    var bytes = await _blobs.read(key);
    if (bytes == null || bytes.isEmpty) {
      bytes = await (_fetching[key] ??= _fetch(book, key).whenComplete(() {
        _fetching.remove(key);
      }));
    }
    await _keep(key, bytes.length);
    return BookBytes(bytes);
  }

  Future<Uint8List> _fetch(BaseItemDto book, String key) async {
    final bytes = await _client.call((api) => api.downloadItemBytes(book.id));
    try {
      await _blobs.write(key, bytes);
    } on StorageFailure catch (e) {
      // Full (the browser's quota): read now, downloaded again next time.
      log.warning('reader', 'book not kept', e.detail);
    }
    return bytes;
  }

  /// [key] opened now, [size] bytes; then the oldest go past the limit.
  Future<void> _keep(String key, int size) async {
    final index = await _index();
    // After every other: two opened within a millisecond (the list keeps
    // milliseconds) would tie, and the one just opened might go.
    var now = DateTime.fromMillisecondsSinceEpoch(
      DateTime.now().millisecondsSinceEpoch,
    );
    for (final b in index.values) {
      if (b.path != key && !now.isAfter(b.used)) {
        now = b.used.add(const Duration(milliseconds: 1));
      }
    }
    index[key] = (path: key, size: size, used: now);
    for (final old in booksToEvict(
      index.values.toList(),
      cacheLimit,
      keep: key,
    )) {
      await _blobs.delete(old);
      index.remove(old);
    }
    try {
      await _store.write(
        _indexKey,
        jsonEncode({
          for (final b in index.values)
            b.path: {'size': b.size, 'used': b.used.millisecondsSinceEpoch},
        }),
      );
    } on StorageFailure catch (e) {
      log.warning('reader', 'book cache list not saved', e.detail);
    }
  }

  Future<Map<String, CachedBook>> _index() async {
    final raw = await _store.read(_indexKey);
    if (raw == null) return {};
    try {
      return {
        for (final MapEntry(:key, :value)
            in (jsonDecode(raw) as Map<String, dynamic>).entries)
          if (value case {'size': final int size, 'used': final int used})
            key: (
              path: key,
              size: size,
              used: DateTime.fromMillisecondsSinceEpoch(used),
            ),
      };
    } on Object catch (e) {
      log.warning('reader', 'book cache list unreadable', e);
      return {};
    }
  }
}

/// A downloaded book: its file, its size, and when it was last opened.
typedef CachedBook = ({String path, int size, DateTime used});

/// Which of [books] to remove so the rest take at most [limit] bytes: the
/// ones opened longest ago first; never [keep] (the book being opened),
/// even when it alone is over the limit.
List<String> booksToEvict(
  List<CachedBook> books,
  int limit, {
  required String keep,
}) {
  var total = books.fold(0, (sum, b) => sum + b.size);
  final oldestFirst = [...books]..sort((a, b) => a.used.compareTo(b.used));
  final evicted = <String>[];
  for (final book in oldestFirst) {
    if (total <= limit) break;
    if (book.path == keep) continue;
    evicted.add(book.path);
    total -= book.size;
  }
  return evicted;
}

/// Where [itemId] of [serverId] is kept in [dir]: one file per server and
/// item (a book edited on the server keeps its id: clearing the cache gets
/// the new file).
///
/// Both ids come from the server, so they are never put in the path as
/// they are: an id like `../../.config/autostart/x` would write outside
/// the cache. Encoded (base64url: letters, digits, `-`, `_`, `=`), they
/// can be neither a separator nor `..`; the check after is a second lock.
File bookCacheFile(Directory dir, String serverId, String itemId) {
  final name = bookCacheKey(serverId, itemId);
  final file = File('${dir.path}${Platform.pathSeparator}$name');
  if (file.parent.absolute.path != dir.absolute.path) {
    throw StateError('Book cache path outside the cache: ${file.path}');
  }
  return file;
}

/// [itemId] of [serverId]'s name in a book cache: a file's on disk, a
/// key in a browser's.
String bookCacheKey(String serverId, String itemId) =>
    base64Url.encode(utf8.encode('$serverId\n$itemId'));

/// While nobody is signed in (see SignedOutLibraryRepository).
class SignedOutBookRepository implements BookRepository {
  const SignedOutBookRepository();

  @override
  Future<BookSource> source(BaseItemDto book) =>
      Future.error(const Unauthorized());

  @override
  Future<void> savePosition(String itemId, int positionTicks) =>
      Future.error(const Unauthorized());

  @override
  Future<void> setRead(String itemId, {required bool read}) =>
      Future.error(const Unauthorized());

  @override
  Future<List<Bookmark>> bookmarks(String itemId) =>
      Future.error(const Unauthorized());

  @override
  Future<BookAnnotations> updateBookmarks(
    String itemId, {
    List<Bookmark> added = const [],
    List<String> removed = const [],
  }) => Future.error(const Unauthorized());

  @override
  Future<List<Highlight>> highlights(String itemId) =>
      Future.error(const Unauthorized());

  @override
  Future<BookAnnotations> updateHighlights(
    String itemId, {
    List<Highlight> changed = const [],
    List<String> removed = const [],
  }) => Future.error(const Unauthorized());

  @override
  Future<BookAnnotations?> syncAnnotations(String itemId) =>
      Future.error(const Unauthorized());

  @override
  Future<bool> highlightsKept() async => false;
}
