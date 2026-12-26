import 'package:flutter/foundation.dart';

import 'bitrate.dart';

/// What the network between this device and the server was seen to carry.
@immutable
class NetworkEstimate {
  const NetworkEstimate(this.measured, {required this.at});

  /// How long an estimate holds. A phone changes networks without the app
  /// hearing of it, and measuring again takes two seconds at most.
  static const freshFor = Duration(minutes: 10);

  final Bitrate measured;
  final DateTime at;

  /// Also false for one from the future: the clock was set back.
  bool isFresh(DateTime now) {
    final age = now.difference(at);
    return !age.isNegative && age < freshFor;
  }

  @override
  bool operator ==(Object other) =>
      other is NetworkEstimate && other.measured == measured && other.at == at;

  @override
  int get hashCode => Object.hash(measured, at);
}
