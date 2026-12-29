import 'package:intl/intl.dart';

import '../../../l10n/l10n.dart';
import '../domain/bitrate.dart';
import '../domain/quality_choice.dart';

/// The qualities to choose from, in Settings and in the player.
const qualityChoices = <QualityChoice>[
  AutomaticQuality(),
  MaximumQuality(),
  LimitedQuality(Bitrate(60000000)),
  LimitedQuality(Bitrate(40000000)),
  LimitedQuality(Bitrate(20000000)),
  LimitedQuality(Bitrate(10000000)),
  LimitedQuality(Bitrate(8000000)),
  LimitedQuality(Bitrate(4000000)),
  LimitedQuality(Bitrate(2000000)),
  LimitedQuality(Bitrate(1000000)),
  LimitedQuality(Bitrate(720000)),
  LimitedQuality(Bitrate(420000)),
];

/// "Automatic", "Maximum", "4 Mbps".
String qualityLabel(QualityChoice choice, AppLocalizations l10n) =>
    switch (choice) {
      AutomaticQuality() => l10n.qualityAutomatic,
      MaximumQuality() => l10n.qualityMaximum,
      LimitedQuality(:final bitrate) => bitrateLabel(bitrate, l10n),
    };

/// "7.5 Mbps" (with the language's decimal mark), "720 kbps".
String bitrateLabel(Bitrate bitrate, AppLocalizations l10n) {
  final bits = bitrate.bitsPerSecond;
  return bits < 1000000
      ? '${bits ~/ 1000} kbps'
      : '${NumberFormat('0.#', l10n.localeName).format(bits / 1000000)} Mbps';
}
