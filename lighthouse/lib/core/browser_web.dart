import 'dart:js_interop';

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
      return null;
    });
  }

  @override
  bool isLandscape = false;

  @override
  bool staysOn = false;
}
