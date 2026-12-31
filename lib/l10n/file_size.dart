import 'package:intl/intl.dart';

import 'generated/app_localizations.dart';

/// [bytes] as people read a file's size: "1.4 GB", "730 MB". In thousands,
/// as phones and disks are sold and labelled.
String fileSize(int bytes, AppLocalizations l10n) {
  String number(double n, String pattern) =>
      NumberFormat(pattern, l10n.localeName).format(n);
  return bytes >= 1e9
      ? l10n.gigabytes(number(bytes / 1e9, '0.0'))
      : l10n.megabytes(number((bytes / 1e6).clamp(1, 999), '0'));
}
