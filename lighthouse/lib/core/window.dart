import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:window_manager/window_manager.dart';

import 'browser.dart';
import 'log.dart';
import 'platform.dart';

/// The app's window, behind an interface so tests (and CI, which may have
/// no window manager) can use a fake.
abstract interface class AppWindow {
  bool get isFullScreen;
  set isFullScreen(bool value);

  /// Whether it is full screen, each time that changes, the app's own
  /// requests included: the user can leave it without the app (Esc in a
  /// browser, the window manager's key), and what shows it must follow.
  Stream<bool> get fullScreenChanges;

  /// Held sideways, whichever way the phone is (a video playing). Nothing
  /// on a desktop.
  bool get isLandscape;
  set isLandscape(bool value);

  /// The screen does not turn off by itself (a book open: reading gives no
  /// input for minutes). Nothing on a desktop, which has its own settings
  /// for that. Video needs no help: media_kit_video does it while playing.
  bool get staysOn;
  set staysOn(bool value);
}

final appWindowProvider = Provider<AppWindow>(
  // window_manager is FFI with no Android side.
  (_) => onWeb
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
  bool isLandscape = false;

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

  bool _landscape = false;

  @override
  bool get isLandscape => _landscape;

  @override
  set isLandscape(bool value) {
    _landscape = value;
    unawaited(
      SystemChrome.setPreferredOrientations([
        // Either side; none: back to following the phone.
        if (value) ...[
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ],
      ]),
    );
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
