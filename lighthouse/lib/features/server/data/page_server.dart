import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/browser.dart';
import '../../../core/platform.dart';

/// The page's meta tag naming the server that served it: the Jellyfin
/// plugin (plugin/WebAppController.cs) adds it, with the server's base URL.
const pageServerMeta = 'jellyfin-server';

/// The Jellyfin server this page was served by, when the plugin served it:
/// the app starts there instead of asking for an address. Null off the web,
/// and on a page served some other way.
final pageServerProvider = Provider<String?>(
  (ref) => onWeb
      ? pageServerAddress(browserPageMeta(pageServerMeta), Uri.base)
      : null,
);

/// The server's address from the meta tag's [content] (a path, like `/` or
/// `/jellyfin/`), on the [page]'s scheme, host and port.
String? pageServerAddress(String? content, Uri page) {
  final path = content?.trim();
  if (path == null || path.isEmpty) return null;
  final server = page.resolve(path);
  if (!(server.isScheme('http') || server.isScheme('https'))) return null;
  // No trailing slash, no query or fragment: as an address is stored.
  final segments = server.pathSegments.where((s) => s.isNotEmpty).toList();
  return Uri(
    scheme: server.scheme,
    host: server.host,
    port: server.hasPort ? server.port : null,
    pathSegments: segments.isEmpty ? null : segments,
  ).toString();
}
