import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/device_levels.dart';
import '../../../core/floating_window.dart';
import '../../../core/window.dart';

/// The volume and mute the user chose, kept while the app runs: the next
/// episode or track (a new player screen, a new engine) starts with them,
/// not at 100 %.
typedef PlayerSound = ({double volume, bool muted});

final playerSoundProvider = NotifierProvider<PlayerSoundNotifier, PlayerSound>(
  PlayerSoundNotifier.new,
);

class PlayerSoundNotifier extends Notifier<PlayerSound> {
  static const initial = (volume: 100.0, muted: false);

  @override
  PlayerSound build() => initial;

  void set({double? volume, bool? muted}) =>
      state = (volume: volume ?? state.volume, muted: muted ?? state.muted);
}

/// Full screen while playing, across items: the player screens alive
/// (the next episode's screen opens before the old one closes) share it,
/// and only the last one to close gives the window back.
final playerFullscreenProvider =
    NotifierProvider<PlayerFullscreenNotifier, bool>(
      PlayerFullscreenNotifier.new,
    );

class PlayerFullscreenNotifier extends Notifier<bool> {
  int _screens = 0;

  /// The way the video holds the screen, once it took it.
  ScreenHold _hold = ScreenHold.free;

  AppWindow get _window => ref.read(appWindowProvider);

  /// How a video holds the screen: free until one takes it.
  ScreenHold get hold => _hold;

  @override
  bool build() {
    final changes = ref.watch(appWindowProvider).fullScreenChanges.listen(_on);
    ref.onDispose(changes.cancel);
    return false;
  }

  /// The window changed: by itself too (Esc in a browser), and then the
  /// button shows it and the next press goes the other way. Only while a
  /// player is open: the reader's full screen is the reader's.
  void _on(bool fullScreen) {
    if (_screens > 0) state = fullScreen;
  }

  /// A player screen opened.
  void enter() => _screens++;

  /// A player screen closed: the last one undoes the full screen it made.
  /// Called from dispose, where providers cannot change: done right after,
  /// unless another player screen opened meanwhile.
  void leave() {
    if (_screens > 0) _screens--;
    if (_screens > 0) return;
    scheduleMicrotask(() {
      if (!ref.mounted || _screens > 0) return;
      if (_hold != ScreenHold.free) {
        _hold = ScreenHold.free;
        _window.hold = ScreenHold.free;
      }
      if (!state) return;
      state = false;
      _window.isFullScreen = false;
    });
  }

  /// A video plays on a phone: sideways and full screen, until the last
  /// player screen closes. Once: what the user changes meanwhile carries
  /// on to the next episode.
  void enterVideo() {
    if (_hold != ScreenHold.free || _screens == 0) return;
    _hold = ScreenHold.sideways;
    _window.hold = _hold;
    if (!state) toggle();
  }

  /// The video turns between sideways and upright (a portrait video, or a
  /// phone held in one hand), and stays so for the next episode.
  void turn() {
    if (_hold == ScreenHold.free || _screens == 0) return;
    _hold = _hold == ScreenHold.sideways
        ? ScreenHold.upright
        : ScreenHold.sideways;
    _window.hold = _hold;
  }

  void toggle() {
    state = !state;
    _window.isFullScreen = state;
  }
}

/// The player floating (a small window over the others, only the picture),
/// across items as full screen is: the last player screen to close gives
/// the window back. The window says when it floats, since Android may do
/// it by itself (the user went Home) or stop (the user expanded it).
final playerFloatingProvider = NotifierProvider<PlayerFloatingNotifier, bool>(
  PlayerFloatingNotifier.new,
);

class PlayerFloatingNotifier extends Notifier<bool> {
  int _screens = 0;

  /// It left full screen to float: back to it when it stops.
  bool _wasFullScreen = false;

  FloatingWindow get _window => ref.read(floatingWindowProvider);

  @override
  bool build() {
    final events = ref.watch(floatingWindowProvider).events.listen(_on);
    ref.onDispose(events.cancel);
    return false;
  }

  void _on(FloatingEvent event) {
    switch (event) {
      case FloatingEvent.entered:
        state = true;
      case FloatingEvent.expanded || FloatingEvent.closed:
        state = false;
        if (_wasFullScreen && _screens > 0) {
          ref.read(playerFullscreenProvider.notifier).toggle();
        }
        _wasFullScreen = false;
      case _:
    }
  }

  /// A player screen opened.
  void enter() => _screens++;

  /// A player screen closed: the last one takes the offer back, and the
  /// window out of floating. Called from dispose, so done right after.
  void leave() {
    if (_screens > 0) _screens--;
    if (_screens > 0) return;
    scheduleMicrotask(() {
      if (!ref.mounted || _screens > 0) return;
      _window.offer(null);
      _wasFullScreen = false;
      if (state) unawaited(_window.leave());
    });
  }

  /// Floats, the picture [aspectRatio] wide to 1 high.
  Future<void> float(double aspectRatio) async {
    if (state) return;
    final fullscreen = ref.read(playerFullscreenProvider.notifier);
    if (_window.leavesFullScreen && ref.read(playerFullscreenProvider)) {
      _wasFullScreen = true;
      fullscreen.toggle();
    }
    if (!await _window.enter(aspectRatio) && _wasFullScreen) {
      _wasFullScreen = false;
      fullscreen.toggle();
    }
  }

  /// Back to the window it floated from.
  Future<void> expand() async {
    if (state) await _window.leave();
  }
}

/// The player's controls locked against touches by mistake (a pocket, a
/// palm, a child): nothing on the screen answers, nor the keys, the
/// phone's volume keys, the notification or a headset, until the padlock
/// is held. Across items, as full screen is: the next episode (a new
/// screen) stays locked, and the last player screen to close unlocks.
final playerLockProvider = NotifierProvider<PlayerLockNotifier, bool>(
  PlayerLockNotifier.new,
);

class PlayerLockNotifier extends Notifier<bool> {
  int _screens = 0;

  @override
  bool build() => false;

  /// A player screen opened.
  void enter() => _screens++;

  /// A player screen closed: the last one unlocks. Called from dispose,
  /// so done right after.
  void leave() {
    if (_screens > 0) _screens--;
    if (_screens > 0) return;
    scheduleMicrotask(() {
      if (ref.mounted && _screens == 0) unlock();
    });
  }

  void lock() => _set(true);

  void unlock() => _set(false);

  void _set(bool locked) {
    if (state == locked) return;
    state = locked;
    // The phone's volume keys are the system's: held by the app meanwhile.
    unawaited(ref.read(deviceLevelsProvider).holdVolumeKeys(hold: locked));
  }
}
