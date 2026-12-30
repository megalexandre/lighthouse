import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'log.dart';

/// The privacy policy on the documentation site (docs/guides/privacy.md),
/// in the app's language. Google Play wants it reachable from the app.
Uri privacyPolicyUrl(String languageCode) => Uri.parse(
  'https://megalexandre.github.io/lighthouse/docs/guides/'
  '${languageCode == 'pt' ? 'privacy.pt-BR' : 'privacy'}',
);

/// Opens a page in the system's browser (a new tab, in a browser). False
/// when nothing could open it: the caller shows the address instead.
final linkOpenerProvider = Provider<Future<bool> Function(Uri link)>(
  (_) => (link) async {
    try {
      return await launchUrl(link, mode: LaunchMode.externalApplication);
    } on PlatformException catch (e) {
      log.warning('links', 'cannot open $link', e.message);
      return false;
    }
  },
);
