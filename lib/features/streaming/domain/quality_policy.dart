import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'bitrate.dart';
import 'network_estimate.dart';
import 'quality_choice.dart';

/// The most a stream may take. The server sends a file that fits as it is,
/// and converts any other down to it.
@immutable
class QualityLimit {
  /// The user's: holds even when it means not playing.
  const QualityLimit.chosen(this.bitrate) : advised = false;

  /// The app's own: a server that cannot convert sends the file as it is.
  const QualityLimit.advised(this.bitrate) : advised = true;

  final Bitrate bitrate;
  final bool advised;

  @override
  bool operator ==(Object other) =>
      other is QualityLimit &&
      other.bitrate == bitrate &&
      other.advised == advised;

  @override
  int get hashCode => Object.hash(bitrate, advised);

  @override
  String toString() => '${advised ? 'advised' : 'chosen'} ${bitrate.megabits}';
}

/// Decides the limit to ask the server for.
class QualityPolicy {
  const QualityPolicy();

  /// The part of the network a stream may take: the rest is for its slow
  /// moments, and for filling the buffer.
  static const _share = 0.75;

  /// The lowest quality Settings offers: below it there is little to see.
  static const _least = Bitrate(420000);

  /// No video takes this much, and the server counts in 32 bits.
  static const _noLimitFrom = Bitrate(1000000000);

  /// Null: no limit. So it is when [network] is not known, as before the
  /// app measured it.
  QualityLimit? limitFor(QualityChoice choice, {NetworkEstimate? network}) {
    switch (choice) {
      case MaximumQuality():
        return null;
      case LimitedQuality(:final bitrate):
        return QualityLimit.chosen(bitrate);
      case AutomaticQuality():
        if (network == null) return null;
        final share = (network.measured.bitsPerSecond * _share).round();
        if (share >= _noLimitFrom.bitsPerSecond) return null;
        return QualityLimit.advised(
          Bitrate(math.max(share, _least.bitsPerSecond)),
        );
    }
  }
}
