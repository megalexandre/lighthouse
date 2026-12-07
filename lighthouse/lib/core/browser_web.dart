import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'failure.dart';
import 'log.dart';
import 'storage.dart';
import 'window.dart';

/// A store in the browser's localStorage, its keys prefixed with [area]
/// (one origin may hold other apps' keys too). It is where jellyfin-web
/// keeps its session as well: the page's origin is the only boundary, as
/// the keyring's user account is on the desktop.
KeyValueStore browserStore(String area) => _LocalStore('lighthouse/$area');

class _LocalStore implements KeyValueStore {
  _LocalStore(this._prefix);

  final String _prefix;

  @override
  Future<String?> read(String key) async =>
      web.window.localStorage.getItem('$_prefix$key');

  /// Full (a few MB per origin) or turned off by the user.
  @override
  Future<void> write(String key, String value) async {
    try {
      web.window.localStorage.setItem('$_prefix$key', value);
    } on Object catch (e) {
      throw StorageFailure('$e', target: StorageTarget.disk);
    }
  }

  @override
  Future<void> delete(String key) async =>
      web.window.localStorage.removeItem('$_prefix$key');
}

/// A [BlobStore] in the browser's IndexedDB, in the object store [name]
/// (one of [_stores]). IndexedDB, not the Cache API: that one exists only
/// on HTTPS or localhost, and a home server is often plain http on the
/// network.
BlobStore browserBlobs(String name) {
  assert(_stores.contains(name), 'no object store "$name"');
  return _IndexedBlobs(name);
}

/// The object stores of the app's database, made when it is first opened.
/// A new one needs [_version] up by one.
const _stores = ['books', 'voice-notes'];
const _version = 1;

Future<web.IDBDatabase>? _database;

Future<web.IDBDatabase> _open() => _database ??= () {
  final done = Completer<web.IDBDatabase>();
  final request = web.window.indexedDB.open('lighthouse', _version);
  request
    ..onupgradeneeded = ((web.Event _) {
      final db = request.result! as web.IDBDatabase;
      for (final store in _stores) {
        if (!db.objectStoreNames.contains(store)) db.createObjectStore(store);
      }
    }).toJS
    ..onsuccess = ((web.Event _) {
      done.complete(request.result! as web.IDBDatabase);
    }).toJS
    ..onerror = ((web.Event _) {
      _database = null;
      done.completeError(
        StorageFailure(
          request.error?.message ?? 'IndexedDB',
          target: StorageTarget.disk,
        ),
      );
    }).toJS;
  return done.future;
}();

/// [request]'s result once it succeeds.
Future<JSAny?> _done(web.IDBRequest request) {
  final done = Completer<JSAny?>();
  request
    ..onsuccess = ((web.Event _) => done.complete(request.result)).toJS
    ..onerror = ((web.Event _) => done.completeError(
      StorageFailure(
        request.error?.message ?? 'IndexedDB',
        target: StorageTarget.disk,
      ),
    )).toJS;
  return done.future;
}

class _IndexedBlobs implements BlobStore {
  _IndexedBlobs(this._name);

  final String _name;

  Future<web.IDBObjectStore> _store(String mode) async =>
      (await _open()).transaction(_name.toJS, mode).objectStore(_name);

  /// A value that cannot be read means "nothing stored", as a file would.
  @override
  Future<Uint8List?> read(String key) async {
    try {
      final value = await _done((await _store('readonly')).get(key.toJS));
      return value.isA<JSUint8Array>() ? (value! as JSUint8Array).toDart : null;
    } on StorageFailure catch (e) {
      log.warning('storage', 'read of "$key" failed', e.detail);
      return null;
    }
  }

  @override
  Future<void> write(String key, Uint8List bytes) async {
    try {
      await _done((await _store('readwrite')).put(bytes.toJS, key.toJS));
    } on StorageFailure {
      rethrow;
    } on Object catch (e) {
      // QuotaExceededError comes thrown, not through onerror.
      throw StorageFailure('$e', target: StorageTarget.disk);
    }
  }

  @override
  Future<void> delete(String key) async {
    try {
      await _done((await _store('readwrite')).delete(key.toJS));
    } on StorageFailure catch (e) {
      log.warning('storage', 'delete of "$key" failed', e.detail);
    }
  }
}

/// The bytes behind [url] (a blob: a recording).
Future<Uint8List> browserFetchBytes(String url) async {
  final response = await web.window.fetch(url.toJS).toDart;
  return (await response.arrayBuffer().toDart).toDart.asUint8List();
}

/// A URL for [bytes] of media [type], for an <audio> to play; give it back
/// with [browserRevokeUrl].
String browserObjectUrl(Uint8List bytes, String type) =>
    web.URL.createObjectURL(
      web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: type)),
    );

void browserRevokeUrl(String url) {
  if (url.startsWith('blob:')) web.URL.revokeObjectURL(url);
}

/// The browser's name, for the server's list of devices ("Firefox",
/// "Chrome"...), as jellyfin-web names itself.
String browserName() {
  final agent = web.window.navigator.userAgent;
  // Edge and Opera say "Chrome" too, and Chrome says "Safari": the more
  // particular ones first.
  for (final (mark, name) in const [
    ('Edg/', 'Edge'),
    ('OPR/', 'Opera'),
    ('Firefox/', 'Firefox'),
    ('Chrome/', 'Chrome'),
    ('Safari/', 'Safari'),
  ]) {
    if (agent.contains(mark)) return name;
  }
  return 'Web browser';
}

/// The content of the page's `<meta name="[name]">`, if it has one.
String? browserPageMeta(String name) =>
    web.document.querySelector('meta[name="$name"]')?.getAttribute('content');

AppWindow browserWindow() => _BrowserWindow();

/// The page's full screen (the Fullscreen API). The browser asks for it to
/// come from a click or key, which is how the player asks.
class _BrowserWindow implements AppWindow {
  @override
  bool get isFullScreen => web.document.fullscreenElement != null;

  @override
  set isFullScreen(bool value) {
    if (value == isFullScreen) return;
    final done = value
        ? web.document.documentElement?.requestFullscreen().toDart
        : web.document.exitFullscreen().toDart;
    done?.catchError((Object e) {
      log.warning('window', 'full screen refused', e);
      // No change comes: what shows it goes back to how the page is.
      _changes.add(isFullScreen);
      return null;
    });
  }

  // Unprefixed: the package's own provider has only WebKit's old name.
  static const _change = web.EventStreamProvider<web.Event>('fullscreenchange');

  StreamSubscription<web.Event>? _page;

  late final StreamController<bool> _changes = StreamController.broadcast(
    onListen: () => _page = _change
        .forTarget(web.document)
        .listen((_) => _changes.add(isFullScreen)),
    onCancel: () => unawaited(_page?.cancel()),
  );

  @override
  Stream<bool> get fullScreenChanges => _changes.stream;

  @override
  ScreenHold hold = ScreenHold.free;

  @override
  bool staysOn = false;
}
