import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:window_manager/window_manager.dart';

import 'browser.dart';
import 'log.dart';
import 'platform.dart';
import 'tizen.dart';

/// The app's window, behind an interface so tests (and CI, which may have
/// no window manager) can use a fake.
abstract interface class AppWindow {
  bool get isFullScreen;
  set isFullScreen(bool value);

  /// Whether it is full screen, each time that changes, the app's own
  /// requests included: the user can leave it without the app (Esc in a
  /// browser, the window manager's key), and what shows it must follow.
  Stream<bool> get fullScreenChanges;

  /// How the phone's screen is held, whichever way the phone is (a video
  /// playing). Nothing on a desktop.
  ScreenHold get hold;
  set hold(ScreenHold value);

  /// The screen does not turn off by itself (a book open: reading gives no
  /// input for minutes). Nothing on a desktop, which has its own settings
  /// for that. Video needs no help: media_kit_video does it while playing.
  bool get staysOn;
  set staysOn(bool value);
}

/// The way the screen is held.
enum ScreenHold {
  /// It follows the phone, as the system's auto-rotate says.
  free,

  /// Landscape, either side.
  sideways,

  /// Portrait.
  upright,
}

final appWindowProvider = Provider<AppWindow>(
  // window_manager is FFI with no Android side.
  (_) => onTizen
      ? TvAppWindow()
      : onWeb
      ? browserWindow()
      : onAndroid
      ? ImmersiveAppWindow()
      : NativeAppWindow(),
);

/// The real window (window_manager 0.7, synchronous native API).
class NativeAppWindow implements AppWindow {
  Window? get _window => WindowManager.instance.getCurrent();

  @override
  bool get isFullScreen => _window?.isFullScreen ?? false;

  @override
  set isFullScreen(bool value) => _window?.isFullScreen = value;

  ListenerId? _listener;

  late final StreamController<bool> _changes = StreamController.broadcast(
    onListen: () => _listener = _window?.addListener((event) {
      switch (event) {
        case WindowEnteredFullScreenEvent():
          _changes.add(true);
        case WindowExitedFullScreenEvent():
          _changes.add(false);
        case _:
      }
    }),
    onCancel: () {
      final id = _listener;
      _listener = null;
      if (id != null) _window?.removeListener(id);
    },
  );

  @override
  Stream<bool> get fullScreenChanges => _changes.stream;

  @override
  ScreenHold hold = ScreenHold.free;

  @override
  bool staysOn = false;
}

/// A Samsung TV's screen, which the app always fills: there is no full
/// screen to go in or out of (the browser's Fullscreen API is no TV's), so
/// it only keeps what the app asked. Nor does the screen turn.
class TvAppWindow implements AppWindow {
  @override
  bool isFullScreen = false;

  @override
  Stream<bool> get fullScreenChanges => const Stream.empty();

  @override
  ScreenHold hold = ScreenHold.free;

  @override
  bool staysOn = false;
}

/// A phone's "full screen": the system bars hidden (immersive mode). They
/// come back for a moment on a swipe from the edge, then hide again.
class ImmersiveAppWindow implements AppWindow {
  bool _fullScreen = false;

  @override
  bool get isFullScreen => _fullScreen;

  @override
  set isFullScreen(bool value) {
    _fullScreen = value;
    unawaited(
      SystemChrome.setEnabledSystemUIMode(
        value ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
      ),
    );
  }

  /// None: sticky, the bars hide again by themselves, so only the app
  /// leaves full screen.
  @override
  Stream<bool> get fullScreenChanges => const Stream.empty();

  ScreenHold _hold = ScreenHold.free;

  /// The way the screen was when the app took it: given back on release.
  bool _wasUpright = true;

  static const _sideways = [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ];

  @override
  ScreenHold get hold => _hold;

  @override
  set hold(ScreenHold value) {
    if (value == _hold) return;
    if (_hold == ScreenHold.free) _wasUpright = _upright;
    _hold = value;
    unawaited(switch (value) {
      ScreenHold.sideways => SystemChrome.setPreferredOrientations(_sideways),
      ScreenHold.upright => SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
      ]),
      ScreenHold.free => _release(),
    });
  }

  /// The screen is taller than wide now.
  static bool get _upright {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    if (views.isEmpty) return true;
    final size = views.first.physicalSize;
    return size.height >= size.width;
  }

  /// Back to following the phone. Released straight from sideways, with
  /// auto-rotate off Android keeps the screen as the app left it: first
  /// back to how it was, and only once it has turned, free.
  Future<void> _release() async {
    final upright = _wasUpright;
    await SystemChrome.setPreferredOrientations(
      upright ? const [DeviceOrientation.portraitUp] : _sideways,
    );
    // The turn takes a moment; a phone that does not turn (it already is
    // that way) gives up waiting soon.
    for (var i = 0; i < 20 && _upright != upright; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      // Taken again meanwhile (the next video): that wins.
      if (_hold != ScreenHold.free) return;
    }
    if (_hold != ScreenHold.free) return;
    await SystemChrome.setPreferredOrientations(const []);
  }

  bool _staysOn = false;

  @override
  bool get staysOn => _staysOn;

  @override
  set staysOn(bool value) {
    _staysOn = value;
    unawaited(
      WakelockPlus.toggle(enable: value).catchError(
        (Object e) => log.warning('window', 'cannot keep the screen on', e),
      ),
    );
  }
}
