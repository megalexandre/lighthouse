import 'dart:math' as math;

import 'bitrate.dart';
import 'stream_health.dart';

/// Decides when a playing stream is too much for the network. Changing it
/// opens it again, which the viewer sees: only when it would stop anyway.
class AdaptationPolicy {
  const AdaptationPolicy();

  /// With more than this loaded, a slow moment may still pass.
  static const _low = Duration(seconds: 15);

  /// With less, still only when it runs out this soon. Any earlier and the
  /// looks still count the good seconds before: the new stream would be too
  /// much as well, and be opened a second time.
  static const _soon = Duration(seconds: 10);

  /// One look at a bad moment does not take the quality all the way down.
  static const _step = 4;

  /// What the network carries, when that is too little for a [stream] of
  /// this bitrate; null while the stream does well enough. [measured]: the
  /// network's speed, where the player can tell it.
  Bitrate? carried(
    StreamHealth health, {
    required Bitrate stream,
    Bitrate? measured,
  }) {
    final dryIn = health.dryIn;
    if (dryIn == null || dryIn > _soon || health.ahead >= _low) return null;
    // Nothing comes in: nor would a smaller stream.
    if (health.loading <= 0) return null;
    final seen =
        measured?.bitsPerSecond ?? stream.bitsPerSecond * health.loading;
    // Played faster, a stream takes as many times more.
    final carried = seen / health.rate;
    // Enough on the whole: a part of the film heavier than the rest.
    if (carried >= stream.bitsPerSecond) return null;
    return Bitrate(math.max(carried, stream.bitsPerSecond / _step).round());
  }
}
