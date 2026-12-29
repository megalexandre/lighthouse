import 'package:flutter/foundation.dart';

/// One look at a stream as it plays, taken once a second.
@immutable
class StreamLook {
  const StreamLook({
    required this.position,
    required this.loadedTo,
    required this.duration,
    required this.playing,
    this.rate = 1,
  });

  final Duration position;

  /// Where in the media what is loaded ends.
  final Duration loadedTo;
  final Duration duration;

  /// Not paused. Also true while it waits for data.
  final bool playing;

  /// Playback speed: 1 is normal.
  final double rate;

  Duration get ahead =>
      loadedTo > position ? loadedTo - position : Duration.zero;

  /// Loaded to its end: nothing more to come.
  bool get complete =>
      duration > Duration.zero &&
      loadedTo >= duration - const Duration(seconds: 1);
}

/// How a stream holds up: what is loaded of it, and how fast that changes.
@immutable
class StreamHealth {
  const StreamHealth({
    required this.ahead,
    required this.loading,
    this.rate = 1,
  });

  /// What is loaded past the position.
  final Duration ahead;

  /// Seconds of the media that load in a second. Under [rate], what is
  /// loaded shrinks.
  final double loading;

  /// Seconds of the media that play in a second.
  final double rate;

  /// When it runs out at this pace; null: it does not.
  Duration? get dryIn =>
      loading >= rate ? null : ahead * (1 / (rate - loading));
}
