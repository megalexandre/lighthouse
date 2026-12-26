import 'package:flutter/foundation.dart';

import 'bitrate.dart';

/// What the network between this device and the server was seen to carry.
@immutable
class NetworkEstimate {
  const NetworkEstimate(this.measured);

  final Bitrate measured;
}
