import 'package:flutter/foundation.dart';

import 'bitrate.dart';

/// One look at a stream being loaded.
@immutable
class NetworkSample {
  const NetworkSample({
    required this.speed,
    required this.ahead,
    required this.aheadBytes,
    this.complete = false,
  });

  /// How fast its data comes in.
  final Bitrate speed;

  /// What is loaded past the position.
  final Duration ahead;
  final int aheadBytes;

  /// Loaded to its end: nothing more to come.
  final bool complete;
}
