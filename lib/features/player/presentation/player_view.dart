import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../api/models/base_item_dto.dart';
import '../../../api/models/media_stream.dart';
import '../../../core/floating_window.dart';
import '../../../core/input_kind.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/ticks.dart';
import '../../../core/window.dart';
import '../../../core/window_size.dart';
import '../../../l10n/l10n.dart';
import '../../../widgets/focus_traversal.dart';
import '../../../widgets/loading_ring.dart';
import '../../library/presentation/item_card.dart';
import '../application/player_carry_over.dart';
import '../application/player_controller.dart';
import '../application/trickplay.dart';
import '../data/playback_repository.dart';
import '../data/player_engine.dart';
import 'osd/floating_controls.dart';
import 'osd/lock.dart';
import 'osd/pause_screen.dart';
import 'osd/player_osd.dart';
import 'osd/seek_bar.dart';
import 'osd/settings_menu.dart';
import 'osd/side_panel.dart';
import 'osd/track_menu.dart';
import 'osd/up_next.dart';
import 'player_keys.dart';
import 'player_overlays.dart';
import 'player_swipes.dart';

/// The player while an item plays: the picture (or the album cover), the
/// on-screen controls that hide after a while, the keys, the "Up next"
/// card and the settings panel.
class PlayerView extends ConsumerStatefulWidget {
  const PlayerView({
    super.key,
    required this.session,
    required this.controller,
    required this.onBack,
    this.onNext,
    this.onPrevious,
    this.onPlay,
    this.upNext,
  });

  final PlayerSession session;
  final PlayerController controller;
  final VoidCallback onBack;

  /// Null when there is nothing after / before.
  final VoidCallback? onNext;
  final VoidCallback? onPrevious;

  /// Plays another episode of the series in this one's place (the side
  /// panel's list), from [start].
  final void Function(BaseItemDto item, {Duration start})? onPlay;

  /// The episode that will play on at the end, for the "Up next" card
  /// (null: nothing plays on).
  final BaseItemDto? upNext;

  @override
  ConsumerState<PlayerView> createState() => _PlayerViewState();
}

class _PlayerViewState extends ConsumerState<PlayerView> {
  static const hideAfter = Duration(seconds: 3);
  static const seekStep = Duration(seconds: 10);
  static const longSeekStep = Duration(seconds: 60);
  static const volumeStep = 5.0;

  /// The subtitles rise this much while the controls are up: above the
  /// seek bar and the row of buttons (the design system says 48 px for its
  /// shorter bar); on a phone, above both rows of buttons.
  double get _subtitleLift =>
      (WindowSize.of(context) == WindowSize.compact ? 148 : 96) +
      _touchRoom(context);

  /// What the controls gain in height on touch: the seek bar's 48 px to
  /// grab instead of 16.
  static double _touchRoom(BuildContext context) =>
      isTouch(context) ? touchTarget - 16 : 0;

  /// How high the bottom controls reach, and a little room above them:
  /// what the "Up next" card and the pause screen keep clear of. On a
  /// phone they have a second row, on touch a taller seek bar.
  static double _controlsHeight(BuildContext context) =>
      136 +
      (WindowSize.of(context) == WindowSize.compact ? 52 : 0) +
      _touchRoom(context);

  PlayerEngine get engine => widget.session.engine;

  /// Music: a cover instead of a picture, and the OSD stays up.
  bool get _isAudio => widget.session.item.type == BaseItemKind.audio;

  bool _osdVisible = true;
  Timer? _hideTimer;

  /// Paused a while: the pause screen is up (see [PauseScreen]).
  bool _pauseScreen = false;
  Timer? _pauseTimer;
  StreamSubscription<bool>? _playing;
  StreamSubscription<FloatingEvent>? _floatingEvents;

  bool get _floating => ref.read(playerFloatingProvider);

  /// Locked (see playerLockProvider): the controls hidden, and the
  /// padlock shown a while at each touch, key or move of the mouse.
  bool get _locked => ref.read(playerLockProvider);
  bool _unlockShown = false;
  bool _unlockHeld = false;
  Timer? _unlockTimer;
  final _unlockFocus = FocusNode(debugLabel: 'unlock');

  /// The settings panel, while open, and the page it opened on.
  SettingsPage? _menu;
  final _menuKey = GlobalKey<SettingsMenuState>();

  /// The side panel this item has (null: none), and whether it is open.
  late final PanelContents? _panelContents = PanelContents.of(
    widget.session.item,
    _chapters,
  );
  bool _panelOpen = false;

  /// The player's keys: focus comes back here when the panel, which takes
  /// it for its list, closes. Never an arrow's stop: on a TV it is the
  /// picture, where the arrows seek, and the way into the controls.
  final _focus = FocusNode(debugLabel: 'player', skipTraversal: true);

  /// Around the controls: whether one of them has the focus.
  final _osdFocus = FocusNode(
    debugLabel: 'player controls',
    canRequestFocus: false,
    skipTraversal: true,
  );

  /// The bar's play / pause, where a remote enters the controls.
  final _playFocus = FocusNode(debugLabel: 'play/pause');

  /// What had the focus when the settings or the side panel opened, to
  /// get it back when they close.
  FocusNode? _opener;

  /// The "Up next" card was dismissed (for this item).
  bool _upNextHidden = false;

  /// Made at the start, not when first used: floating, the seek bar may
  /// never ask, and dispose cannot read providers.
  late final TrickplayThumbnails? _thumbnails;

  /// The seek bar's chapter marks.
  late final List<SeekChapter> _chapters = [
    for (final ch in widget.session.item.chapters)
      (start: ticksToDuration(ch.startPositionTicks), name: ch.name),
  ];

  @override
  void initState() {
    super.initState();
    // The next episode of a locked player opens locked: the padlock shows
    // where to unlock.
    if (_locked) {
      _osdVisible = false;
      _unlockShown = true;
      _scheduleUnlockHide();
    }
    _thumbnails = TrickplayThumbnails.of(
      widget.session.item,
      widget.session.plan.source.id,
      ref.read(playbackRepositoryProvider),
    );
    // Paused: keep the OSD up. Playing: hide it after a while.
    _playing = engine.playingStream.listen((playing) {
      if (playing) {
        _leavePauseScreen();
        _scheduleHide();
      } else {
        _show(hide: false);
        _armPauseScreen();
      }
      _offerFloating();
    });
    _floatingEvents = ref
        .read(floatingWindowProvider)
        .events
        .listen(_onFloatingEvent);
    _scheduleHide();
    // Not now: providers cannot change while the tree builds.
    scheduleMicrotask(() {
      if (mounted && isTouch(context) && !_isAudio) {
        ref.read(playerFullscreenProvider.notifier).enterVideo();
      }
    });
  }

  /// The window's size is known here (and changes land here): the lift
  /// follows the controls' height.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    engine.setSubtitleLift(_osdVisible && !_floating ? _subtitleLift : 0);
    _offerFloating();
  }

  @override
  void dispose() {
    unawaited(_floatingEvents?.cancel());
    _focus.dispose();
    _osdFocus.dispose();
    _playFocus.dispose();
    _unlockFocus.dispose();
    _unlockTimer?.cancel();
    _hideTimer?.cancel();
    _pauseTimer?.cancel();
    unawaited(_playing?.cancel());
    _thumbnails?.dispose();
    super.dispose();
  }

  /// Full screen; floating, back to the window it floated from. A TV has
  /// no system bars to hide: always full screen.
  void _toggleFullscreen() {
    if (_floating) {
      unawaited(ref.read(playerFloatingProvider.notifier).expand());
    } else if (inputKind(context) != InputKind.remote) {
      ref.read(playerFullscreenProvider.notifier).toggle();
    }
  }

  /// How the video holds the phone's screen (free: no turning).
  ScreenHold get _held => ref.read(playerFullscreenProvider.notifier).hold;

  void _turn() {
    ref.read(playerFullscreenProvider.notifier).turn();
    setState(() {});
  }

  /// The picture's width to its height, as the server describes the
  /// stream (16:9 when it does not say).
  double get _aspectRatio {
    final video = widget.session.plan.source.mediaStreams
        .where((s) => s.type == MediaStreamType.video)
        .firstOrNull;
    final (width, height) = (video?.width ?? 0, video?.height ?? 0);
    return width > 0 && height > 0 ? width / height : 16 / 9;
  }

  /// What the window floats with: a video only, and on Android, while it
  /// plays, it floats by itself when the user goes Home.
  void _offerFloating() {
    if (_isAudio || !mounted) return;
    // Locked, nothing to float with: going Home pauses, as without it.
    if (_locked) return ref.read(floatingWindowProvider).offer(null);
    final l10n = context.l10n;
    ref.read(floatingWindowProvider).offer((
      aspectRatio: _aspectRatio,
      playing: engine.playing,
      play: l10n.play,
      pause: l10n.pause,
      back10: l10n.back10,
      forward10: l10n.forward10,
    ));
  }

  Future<void> _toggleFloating() async {
    final floating = ref.read(playerFloatingProvider.notifier);
    if (_floating) return floating.expand();
    if (_isAudio || !(ref.read(floatingSupportedProvider).value ?? false)) {
      return;
    }
    // Nothing of the controls fits in there.
    _leavePauseScreen();
    setState(() {
      _menu = null;
      _panelOpen = false;
    });
    await floating.float(_aspectRatio);
  }

  /// The floating window's own buttons (Android's), and its X.
  void _onFloatingEvent(FloatingEvent event) {
    switch (event) {
      case FloatingEvent.playPause ||
              FloatingEvent.seekBack ||
              FloatingEvent.seekForward
          when _locked:
        return;
      case FloatingEvent.closed:
        widget.onBack();
      case FloatingEvent.playPause:
        unawaited(engine.playOrPause());
      case FloatingEvent.seekBack:
        unawaited(_seekBy(-seekStep));
      case FloatingEvent.seekForward:
        unawaited(_seekBy(seekStep));
      case FloatingEvent.entered || FloatingEvent.expanded:
        // The subtitles sit low in the small window.
        engine.setSubtitleLift(
          event == FloatingEvent.expanded && _osdVisible ? _subtitleLift : 0,
        );
    }
  }

  void _setOsd(bool visible) {
    if (_osdVisible == visible) return;
    // Hidden controls keep no focus: the keys go back to the picture.
    if (!visible && _osdFocus.hasFocus) _focus.requestFocus();
    setState(() => _osdVisible = visible);
    engine.setSubtitleLift(visible && !_floating ? _subtitleLift : 0);
  }

  void _show({bool hide = true}) {
    if (_locked) return;
    _setOsd(true);
    if (hide) _scheduleHide();
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    if (_isAudio) return;
    _hideTimer = Timer(hideAfter, () {
      // Not while a menu is open: the user is choosing. Paused, only over
      // the pause screen.
      if (mounted &&
          (engine.playing || _pauseScreen) &&
          _menu == null &&
          !_panelOpen) {
        _setOsd(false);
      }
    });
  }

  /// Paused: the pause screen in a while, unless something else is up
  /// by then (a menu, the panel, the lock, the floating window).
  void _armPauseScreen() {
    _pauseTimer?.cancel();
    if (_isAudio) return;
    _pauseTimer = Timer(PauseScreen.after, () {
      if (!mounted ||
          engine.playing ||
          _locked ||
          _floating ||
          _menu != null ||
          _panelOpen) {
        return;
      }
      setState(() => _pauseScreen = true);
      _setOsd(false);
    });
  }

  void _leavePauseScreen() {
    _pauseTimer?.cancel();
    if (_pauseScreen) setState(() => _pauseScreen = false);
  }

  Future<void> _seekBy(Duration delta) async {
    final target = engine.position + delta;
    final end = engine.duration;
    await engine.seek(
      target < Duration.zero
          ? Duration.zero
          : (end > Duration.zero && target > end ? end : target),
    );
    _show();
  }

  Future<void> _previous() async {
    final previous = widget.onPrevious;
    if (previous == null ||
        engine.position > PlayerController.restartThreshold) {
      await engine.seek(Duration.zero);
    } else {
      previous();
    }
  }

  Future<void> _next() async => widget.onNext?.call();

  void _lock() {
    _hideTimer?.cancel();
    _leavePauseScreen();
    setState(() {
      _menu = null;
      _panelOpen = false;
    });
    ref.read(playerLockProvider.notifier).lock();
    _setOsd(false);
    _offerFloating();
    _revealUnlock(focus: !isTouch(context));
  }

  void _unlock() {
    _unlockTimer?.cancel();
    setState(() {
      _unlockShown = false;
      _unlockHeld = false;
    });
    ref.read(playerLockProvider.notifier).unlock();
    _focus.requestFocus();
    _offerFloating();
    _show();
  }

  /// The padlock, for a while; [focus]: with the keys' focus, so Enter or
  /// Space held unlocks.
  void _revealUnlock({bool focus = false}) {
    if (!_unlockShown) setState(() => _unlockShown = true);
    if (focus) {
      // Once it is built.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _unlockShown) _unlockFocus.requestFocus();
      });
    }
    _scheduleUnlockHide();
  }

  void _scheduleUnlockHide() {
    _unlockTimer?.cancel();
    _unlockTimer = Timer(hideAfter, () {
      if (!mounted || _unlockHeld) return;
      if (_unlockFocus.hasFocus) _focus.requestFocus();
      setState(() => _unlockShown = false);
    });
  }

  void _onUnlockHolding(bool held) {
    _unlockHeld = held;
    if (held) {
      _unlockTimer?.cancel();
    } else {
      _scheduleUnlockHide();
    }
  }

  void _openMenu(SettingsPage page) {
    _leavePauseScreen();
    _rememberOpener();
    setState(() {
      _menu = page;
      _panelOpen = false;
    });
    _show(hide: false);
  }

  void _togglePanel() {
    if (_panelContents == null) return;
    if (_panelOpen) return _closePanel();
    _leavePauseScreen();
    _rememberOpener();
    setState(() {
      _panelOpen = true;
      _menu = null;
    });
    _show(hide: false);
  }

  void _closePanel() {
    if (!_panelOpen) return;
    setState(() => _panelOpen = false);
    _giveFocusBack();
    _scheduleHide();
    if (!engine.playing) _armPauseScreen();
  }

  void _closeMenu() {
    if (_menu == null) return;
    setState(() => _menu = null);
    _giveFocusBack();
    _scheduleHide();
    if (!engine.playing) _armPauseScreen();
  }

  /// The control that opens the settings or the panel (a remote's way in)
  /// gets the focus back when they close; nothing focused, the picture.
  void _rememberOpener() {
    final focused = FocusManager.instance.primaryFocus;
    _opener = focused != null && _osdFocus.hasFocus ? focused : null;
  }

  void _giveFocusBack() {
    final opener = _opener;
    _opener = null;
    (opener?.context?.mounted ?? false ? opener! : _focus).requestFocus();
  }

  /// A remote goes into the controls: they show, the focus on play /
  /// pause (once they can take it: hidden, they cannot).
  void _enterControls() {
    if (_osdVisible) {
      _show();
      return _playFocus.requestFocus();
    }
    _show();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _osdVisible) _playFocus.requestFocus();
    });
  }

  /// Esc or the system's Back: in the menu one level up, then closed (not
  /// leaving the player); floating, back to the window. A remote's then
  /// hides the controls, and takes the focus off a card over the picture
  /// (the pause screen's, "Up next"). Otherwise out of the player.
  void _back() {
    if (_locked) return _revealUnlock(focus: !isTouch(context));
    if (_floating) {
      return unawaited(ref.read(playerFloatingProvider.notifier).expand());
    }
    if (_panelOpen) return _closePanel();
    if (_menu != null) {
      if (!(_menuKey.currentState?.back() ?? false)) _closeMenu();
      return;
    }
    // Music keeps its controls up: Back leaves.
    if (inputKind(context) == InputKind.remote && !_isAudio) {
      if (_osdVisible) {
        _hideTimer?.cancel();
        return _setOsd(false);
      }
      if (!_focus.hasPrimaryFocus) return _focus.requestFocus();
    }
    widget.onBack();
  }

  /// The arrows, which a list or the controls may take for themselves.
  static final _arrows = {
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowRight,
  };

  /// A remote's center (some send Enter).
  static final _center = {
    LogicalKeyboardKey.select,
    LogicalKeyboardKey.enter,
    LogicalKeyboardKey.numpadEnter,
  };

  /// A remote's arrows and center, which do not do what a keyboard's do:
  /// with the focus on the picture, left and right seek (as the keys do)
  /// and the others go into the controls (up and down are not the
  /// volume: that is the TV's); with it on a control, they move between
  /// the controls and press them. Null: the key does what it does on a
  /// keyboard.
  KeyEventResult? _onRemote(KeyEvent event) {
    final key = event.logicalKey;
    final arrow = _arrows.contains(key);
    if (!arrow && !_center.contains(key)) return null;
    if (!_focus.hasPrimaryFocus) {
      _show();
      return KeyEventResult.ignored;
    }
    if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowRight) {
      return null;
    }
    if (event is KeyDownEvent) _enterControls();
    return KeyEventResult.handled;
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    // Locked, every key is the lock's: it shows the padlock, with the
    // focus, which holds Enter and Space itself.
    if (_locked) {
      if (event is KeyDownEvent) _revealUnlock(focus: true);
      return KeyEventResult.handled;
    }
    if ((_menu != null || _panelOpen) &&
        event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape) {
      _back();
      return KeyEventResult.handled;
    }
    // The panel's list takes the rest (arrows, Enter, Space), but for its
    // own key.
    if (_panelOpen &&
        !(event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.keyC)) {
      return KeyEventResult.ignored;
    }
    // The settings' rows take the arrows.
    if (_menu != null && _arrows.contains(event.logicalKey)) {
      return KeyEventResult.ignored;
    }
    final remote = inputKind(context) == InputKind.remote;
    if (remote) {
      if (_onRemote(event) case final result?) return result;
    }
    final action = playerActionFor(
      event,
      HardwareKeyboard.instance,
      remote: remote,
    );
    if (action == null) return KeyEventResult.ignored;
    final c = widget.controller;
    final done = switch (action) {
      PlayerAction.playPause => engine.playOrPause(),
      PlayerAction.play => engine.play(),
      PlayerAction.pause => engine.pause(),
      PlayerAction.stop => Future.sync(widget.onBack),
      PlayerAction.back => Future.sync(
        _floating || inputKind(context) == InputKind.remote
            ? _back
            : widget.onBack,
      ),
      PlayerAction.seekBack => _seekBy(-seekStep),
      PlayerAction.seekForward => _seekBy(seekStep),
      PlayerAction.seekBackLong => _seekBy(-longSeekStep),
      PlayerAction.seekForwardLong => _seekBy(longSeekStep),
      PlayerAction.volumeUp => c.changeVolume(volumeStep),
      PlayerAction.volumeDown => c.changeVolume(-volumeStep),
      PlayerAction.mute => c.toggleMute(),
      PlayerAction.nextAudio => c.cycleAudio(),
      PlayerAction.previousAudio => c.cycleAudio(back: true),
      PlayerAction.nextSubtitle => c.cycleSubtitles(),
      PlayerAction.previousSubtitle => c.cycleSubtitles(back: true),
      PlayerAction.toggleSubtitles => c.toggleSubtitles(),
      PlayerAction.fullscreen => Future.sync(_toggleFullscreen),
      PlayerAction.next => _next(),
      PlayerAction.previous => _previous(),
      PlayerAction.contents =>
        _floating ? Future<void>.value() : Future.sync(_togglePanel),
      PlayerAction.floating => _toggleFloating(),
    };
    switch (action) {
      // A track that needs a new stream can fail: said, as from the menu.
      case PlayerAction.nextAudio ||
          PlayerAction.previousAudio ||
          PlayerAction.nextSubtitle ||
          PlayerAction.previousSubtitle ||
          PlayerAction.toggleSubtitles:
        reportFailure(context, done, context.l10n.trackChangeFailed);
      case _:
        unawaited(done);
    }
    _show();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final c = widget.controller;
    final tokens = context.tokens;
    final floating = ref.watch(playerFloatingProvider);
    final locked = ref.watch(playerLockProvider);
    // The system's Back (Android) does what Esc does; leaving saves the
    // resume point first (onBack), so the route is never popped directly.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Focus(
        focusNode: _focus,
        autofocus: true,
        onKeyEvent: _onKey,
        child: MouseRegion(
          cursor: _osdVisible || floating || (locked && _unlockShown)
              ? MouseCursor.defer
              : SystemMouseCursors.none,
          onHover: floating ? null : (_) => locked ? _revealUnlock() : _show(),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (isTouch(context) && !_isAudio)
                // As phone players do: a tap shows or hides the controls
                // (play / pause is their button), a double tap on either
                // half goes back or on 10 s, and swipes change the
                // brightness, the volume and the position.
                PlayerSwipes(
                  engine: engine,
                  enabled: !locked,
                  child: _Picture(
                    session: session,
                    onTap: locked
                        ? _revealUnlock
                        : () => _osdVisible ? _setOsd(false) : _show(),
                    onDoubleTapAt: locked
                        ? null
                        : (side) => unawaited(
                            _seekBy(side < 0 ? -seekStep : seekStep),
                          ),
                  ),
                )
              else
                // The mouse wheel over the picture: the volume, as the
                // up and down keys.
                Listener(
                  onPointerSignal: (event) {
                    if (locked) return _revealUnlock();
                    if (event case PointerScrollEvent(:final scrollDelta)
                        when scrollDelta.dy != 0) {
                      unawaited(
                        c.changeVolume(
                          scrollDelta.dy < 0 ? volumeStep : -volumeStep,
                        ),
                      );
                      _show();
                    }
                  },
                  child: _Picture(
                    session: session,
                    onTap: locked
                        ? _revealUnlock
                        : () {
                            unawaited(engine.playOrPause());
                            _show();
                          },
                    onDoubleTap: _isAudio || locked ? null : _toggleFullscreen,
                  ),
                ),
              // Android's floating window takes no touch: only the picture
              // (its buttons are the system's). The desktop's has a few
              // of its own, on hover.
              if (floating) ...[
                _Buffering(engine: engine),
                if (!isTouch(context))
                  FloatingControls(
                    engine: engine,
                    onExpand: () => unawaited(
                      ref.read(playerFloatingProvider.notifier).expand(),
                    ),
                    onClose: widget.onBack,
                    onSeekBy: _seekBy,
                    onDrag: ref.read(floatingWindowProvider).startDragging,
                  ),
              ] else
                ..._controls(session, c, tokens, locked: locked),
            ],
          ),
        ),
      ),
    );
  }

  /// Over the picture in the full window: the notice of a lost
  /// connection, the spinner, the controls, the "Up next" card, and the
  /// side panel or the settings, when open.
  List<Widget> _controls(
    PlayerSession session,
    PlayerController c,
    AppTokens tokens, {
    required bool locked,
  }) => [
    if (session.interruptedAt case final Duration at)
      // Said, but its buttons wait for the unlock.
      IgnorePointer(
        ignoring: locked,
        child: InterruptedNotice(
          at: at,
          onResume: c.resumeAfterInterruption,
          onBack: widget.onBack,
        ),
      ),
    _Buffering(engine: engine),
    if (_pauseScreen && !locked)
      PauseScreen(
        item: session.item,
        engine: engine,
        bottomRoom: _controlsHeight(context),
        onPlay: (episode) => widget.onPlay?.call(episode),
        chapters: _chapters,
        mediaSourceId: session.plan.source.id,
        // Picking a chapter goes there and plays on.
        onSeek: (start) =>
            unawaited(engine.seek(start).then((_) => engine.play())),
        onAll: _panelContents == null ? null : _togglePanel,
      ),
    AnimatedOpacity(
      // Keyed: the pause screen leaves as a menu opens, and unkeyed the
      // controls would be built anew, losing the one that opened it.
      key: const ValueKey('controls'),
      opacity: _osdVisible ? 1 : 0,
      // In quickly, out slowly.
      duration: Duration(milliseconds: _osdVisible ? 200 : 400),
      child: IgnorePointer(
        ignoring: !_osdVisible,
        // Hidden, nothing in them takes the focus: a remote's arrows stay
        // with what shows.
        child: Focus(
          focusNode: _osdFocus,
          child: ExcludeFocus(
            excluding: !_osdVisible,
            child: PlayerOsd(
              session: session,
              controller: c,
              chapters: _chapters,
              thumbnails: _thumbnails,
              fullscreen: ref.watch(playerFullscreenProvider),
              onFullscreen: inputKind(context) == InputKind.remote
                  ? null
                  : _toggleFullscreen,
              onNext: widget.onNext == null ? null : _next,
              onPrevious: _previous,
              onSeekBy: _seekBy,
              onBack: widget.onBack,
              onInteract: _show,
              onMenu: _openMenu,
              showCenterPlay: !_isAudio && !_pauseScreen,
              showTitle: !_pauseScreen,
              panel: _panelContents,
              onPanel: _togglePanel,
              onFloating:
                  !_isAudio &&
                      (ref.watch(floatingSupportedProvider).value ?? false)
                  ? () => unawaited(_toggleFloating())
                  : null,
              onLock: _lock,
              onTurn: _held == ScreenHold.free ? null : _turn,
              upright: _held == ScreenHold.upright,
              playFocus: _playFocus,
            ),
          ),
        ),
      ),
    ),
    if (widget.upNext case final BaseItemDto next
        // The panel lists what comes next anyway.
        when !_upNextHidden && !_panelOpen && !locked && !_pauseScreen)
      _UpNextLayer(
        engine: engine,
        next: next,
        raised: _osdVisible,
        // Clear of the panel's tab on the right edge.
        besideTab: _panelContents != null && _osdVisible,
        onWatchNow: () => unawaited(_next()),
        onHide: () => setState(() => _upNextHidden = true),
      ),
    if (_panelContents case final PanelContents contents when _panelOpen) ...[
      MenuBarrier(onDismiss: _closePanel),
      PlayerSidePanel(
        contents: contents,
        session: session,
        chapters: _chapters,
        onClose: _closePanel,
        onSeek: (start) {
          unawaited(engine.seek(start));
          _show(hide: false);
        },
        onPlay: (episode) {
          _closePanel();
          // From where it was left: the card in the panel says so.
          widget.onPlay?.call(episode, start: resumePosition(episode));
        },
      ),
    ],
    if (_menu case final SettingsPage page) ...[
      MenuBarrier(onDismiss: _closeMenu),
      Positioned(
        right: tokens.space(6),
        // The room a long page has on a phone on its side.
        top: tokens.space(4),
        bottom: 88,
        child: Align(
          alignment: Alignment.bottomRight,
          // Its own: its rows take the focus when it opens (autofocus), and
          // the arrows stay among them.
          child: FocusScope(
            child: TrackMenu(
              menuKey: _menuKey,
              page: page,
              session: session,
              controller: c,
              onClose: _closeMenu,
            ),
          ),
        ),
      ),
    ],
    if (locked && _isAudio) LockedSongTime(engine: engine),
    if (locked && _unlockShown)
      UnlockButton(
        focusNode: _unlockFocus,
        onUnlock: _unlock,
        onHolding: _onUnlockHolding,
      ),
  ];
}

/// The video (or a song's cover), full size, and what a tap and a double
/// tap on it do: [onDoubleTapAt] is told the half, -1 left or 1 right.
class _Picture extends StatefulWidget {
  const _Picture({
    required this.session,
    required this.onTap,
    this.onDoubleTap,
    this.onDoubleTapAt,
  });

  final PlayerSession session;
  final VoidCallback onTap;
  final VoidCallback? onDoubleTap;
  final void Function(int side)? onDoubleTapAt;

  @override
  State<_Picture> createState() => _PictureState();
}

class _PictureState extends State<_Picture> {
  int _side = 1;

  @override
  Widget build(BuildContext context) {
    final at = widget.onDoubleTapAt;
    return LayoutBuilder(
      builder: (context, constraints) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onDoubleTapDown: at == null
            ? null
            : (d) => _side = d.localPosition.dx < constraints.maxWidth / 2
                  ? -1
                  : 1,
        onDoubleTap: at == null ? widget.onDoubleTap : () => at(_side),
        child: widget.session.item.type == BaseItemKind.audio
            ? AudioCover(item: widget.session.item)
            : Center(child: widget.session.engine.buildVideo()),
      ),
    );
  }
}

/// A spinner while mpv waits for data.
class _Buffering extends StatelessWidget {
  const _Buffering({required this.engine});

  final PlayerEngine engine;

  @override
  Widget build(BuildContext context) => StreamBuilder<bool>(
    stream: engine.bufferingStream,
    builder: (_, snap) => (snap.data ?? false)
        ? const Center(child: LoadingRing(size: 48, onMedia: true))
        : const SizedBox.shrink(),
  );
}

/// The "Up next" card, in the last seconds of an episode that plays on:
/// bottom right, [raised] above the controls while they are up.
class _UpNextLayer extends StatelessWidget {
  const _UpNextLayer({
    required this.engine,
    required this.next,
    required this.raised,
    required this.besideTab,
    required this.onWatchNow,
    required this.onHide,
  });

  final PlayerEngine engine;
  final BaseItemDto next;
  final bool raised;

  /// The side panel's tab is on the right edge: the card leaves it room.
  final bool besideTab;
  final VoidCallback onWatchNow;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return StreamBuilder<Duration>(
      stream: engine.positionStream,
      builder: (context, _) {
        final length = engine.duration;
        final remaining = length - engine.position;
        if (length <= Duration.zero ||
            remaining > UpNextCard.countdown ||
            remaining < Duration.zero) {
          return const SizedBox.shrink();
        }
        return Positioned(
          right: tokens.space(6) + (besideTab ? touchTarget : 0),
          // Above the controls while they are up: on a phone they have a
          // second row, on touch a taller seek bar.
          bottom: raised
              ? _PlayerViewState._controlsHeight(context)
              : tokens.space(6),
          // On a TV it takes the remote: the center watches now, Back
          // goes back to the picture.
          child: TakeFocus(
            enabled: focusOnOpen(context),
            child: UpNextCard(
              next: next,
              remaining: remaining,
              onWatchNow: onWatchNow,
              onHide: onHide,
            ),
          ),
        );
      },
    );
  }
}
