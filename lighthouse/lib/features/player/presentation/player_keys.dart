import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// What a key does in the player.
enum PlayerAction {
  playPause,

  /// A remote's Play ([playerActionFor]).
  play,
  pause,
  stop,
  back,
  seekBack,
  seekForward,
  seekBackLong,
  seekForwardLong,
  volumeUp,
  volumeDown,
  mute,
  nextAudio,
  previousAudio,
  nextSubtitle,
  previousSubtitle,
  toggleSubtitles,
  fullscreen,

  /// Next / previous episode or track ("step" in keyboard.json).
  next,
  previous,

  /// The side panel: the series' episodes, or the movie's chapters.
  contents,

  /// A small window over the others, or back to the window.
  floating,
}

/// The player's keys, ported from jellyfin-desktop's
/// resources/inputmaps/keyboard.json (the entries that apply to a video
/// player), plus arrows / M as on jellyfin-web's player. A modifier must
/// match exactly: Ctrl+A is not A.
const playerKeyBindings = <(SingleActivator, PlayerAction)>[
  (SingleActivator(LogicalKeyboardKey.space), PlayerAction.playPause),
  (SingleActivator(LogicalKeyboardKey.keyK), PlayerAction.playPause),
  (SingleActivator(LogicalKeyboardKey.keyP), PlayerAction.playPause),
  (SingleActivator(LogicalKeyboardKey.mediaPlayPause), PlayerAction.playPause),
  (SingleActivator(LogicalKeyboardKey.mediaPlay), PlayerAction.playPause),
  (
    SingleActivator(LogicalKeyboardKey.keyP, control: true, shift: true),
    PlayerAction.playPause,
  ),
  (SingleActivator(LogicalKeyboardKey.keyP, control: true), PlayerAction.pause),
  (SingleActivator(LogicalKeyboardKey.mediaPause), PlayerAction.pause),
  (SingleActivator(LogicalKeyboardKey.keyX), PlayerAction.stop),
  (SingleActivator(LogicalKeyboardKey.mediaStop), PlayerAction.stop),
  (
    SingleActivator(LogicalKeyboardKey.keyS, control: true, shift: true),
    PlayerAction.stop,
  ),
  (SingleActivator(LogicalKeyboardKey.escape), PlayerAction.back),
  (SingleActivator(LogicalKeyboardKey.backspace), PlayerAction.back),
  (SingleActivator(LogicalKeyboardKey.keyB), PlayerAction.back),
  (
    SingleActivator(LogicalKeyboardKey.arrowLeft, includeRepeats: true),
    PlayerAction.seekBack,
  ),
  (
    SingleActivator(LogicalKeyboardKey.arrowRight, includeRepeats: true),
    PlayerAction.seekForward,
  ),
  (SingleActivator(LogicalKeyboardKey.pageUp), PlayerAction.seekBackLong),
  (SingleActivator(LogicalKeyboardKey.mediaRewind), PlayerAction.seekBackLong),
  (
    SingleActivator(LogicalKeyboardKey.keyB, control: true, shift: true),
    PlayerAction.seekBackLong,
  ),
  (SingleActivator(LogicalKeyboardKey.pageDown), PlayerAction.seekForwardLong),
  (
    SingleActivator(LogicalKeyboardKey.mediaFastForward),
    PlayerAction.seekForwardLong,
  ),
  (
    SingleActivator(LogicalKeyboardKey.keyG, control: true, shift: true),
    PlayerAction.seekForwardLong,
  ),
  (
    SingleActivator(LogicalKeyboardKey.arrowUp, includeRepeats: true),
    PlayerAction.volumeUp,
  ),
  (
    SingleActivator(LogicalKeyboardKey.arrowDown, includeRepeats: true),
    PlayerAction.volumeDown,
  ),
  (SingleActivator(LogicalKeyboardKey.keyM), PlayerAction.mute),
  (SingleActivator(LogicalKeyboardKey.keyA), PlayerAction.nextAudio),
  (
    SingleActivator(LogicalKeyboardKey.keyA, control: true),
    PlayerAction.previousAudio,
  ),
  (SingleActivator(LogicalKeyboardKey.keyL), PlayerAction.nextSubtitle),
  (
    SingleActivator(LogicalKeyboardKey.keyL, control: true),
    PlayerAction.previousSubtitle,
  ),
  (SingleActivator(LogicalKeyboardKey.keyS), PlayerAction.toggleSubtitles),
  (SingleActivator(LogicalKeyboardKey.f11), PlayerAction.fullscreen),
  (
    SingleActivator(LogicalKeyboardKey.f11, shift: true),
    PlayerAction.fullscreen,
  ),
  (SingleActivator(LogicalKeyboardKey.keyF), PlayerAction.fullscreen),
  // Not in keyboard.json: C for "contents" (episodes or chapters).
  (SingleActivator(LogicalKeyboardKey.keyC), PlayerAction.contents),
  // Nor this: I for picture in picture, as in YouTube's miniplayer.
  (SingleActivator(LogicalKeyboardKey.keyI), PlayerAction.floating),
  (
    SingleActivator(LogicalKeyboardKey.enter, alt: true),
    PlayerAction.fullscreen,
  ),
  (SingleActivator(LogicalKeyboardKey.backslash), PlayerAction.fullscreen),
  (
    SingleActivator(LogicalKeyboardKey.keyF, control: true, meta: true),
    PlayerAction.fullscreen,
  ),
  (SingleActivator(LogicalKeyboardKey.mediaTrackNext), PlayerAction.next),
  (SingleActivator(LogicalKeyboardKey.end), PlayerAction.next),
  (SingleActivator(LogicalKeyboardKey.keyN, shift: true), PlayerAction.next),
  (
    SingleActivator(LogicalKeyboardKey.mediaTrackPrevious),
    PlayerAction.previous,
  ),
  (SingleActivator(LogicalKeyboardKey.home), PlayerAction.previous),
  (
    SingleActivator(LogicalKeyboardKey.keyB, control: true),
    PlayerAction.previous,
  ),
  (
    SingleActivator(LogicalKeyboardKey.keyP, shift: true),
    PlayerAction.previous,
  ),
];

/// The action [event] triggers, or null. On a TV's [remote] Play only
/// plays: it has a Pause of its own beside it (a Samsung remote has both).
/// A keyboard's one play / pause key comes as Play on Linux, so there it
/// toggles.
PlayerAction? playerActionFor(
  KeyEvent event,
  HardwareKeyboard keyboard, {
  bool remote = false,
}) {
  if (remote &&
      const SingleActivator(LogicalKeyboardKey.mediaPlay)
          .accepts(event, keyboard)) {
    return PlayerAction.play;
  }
  for (final (activator, action) in playerKeyBindings) {
    if (activator.accepts(event, keyboard)) return action;
  }
  return null;
}
