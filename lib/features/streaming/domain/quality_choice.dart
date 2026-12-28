import 'package:flutter/foundation.dart';

import 'bitrate.dart';

/// The quality the user picked for this device, in Settings.
@immutable
sealed class QualityChoice {
  const QualityChoice();
}

/// What the network carries, the default: the app sees to it.
final class AutomaticQuality extends QualityChoice {
  const AutomaticQuality();

  @override
  bool operator ==(Object other) => other is AutomaticQuality;

  @override
  int get hashCode => (AutomaticQuality).hashCode;
}

/// The files as they are, whatever the network.
final class MaximumQuality extends QualityChoice {
  const MaximumQuality();

  @override
  bool operator ==(Object other) => other is MaximumQuality;

  @override
  int get hashCode => (MaximumQuality).hashCode;
}

/// Never more than [bitrate].
final class LimitedQuality extends QualityChoice {
  const LimitedQuality(this.bitrate);

  final Bitrate bitrate;

  @override
  bool operator ==(Object other) =>
      other is LimitedQuality && other.bitrate == bitrate;

  @override
  int get hashCode => bitrate.hashCode;
}
