import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

import 'dns_cache.dart';

/// dio's own keeps an idle connection for 3 s, so a pause that long made
/// the next call connect again. A minute stays under the usual keep-alive
/// of a reverse proxy (nginx: 75 s) and of Jellyfin (Kestrel: 130 s); a
/// connection the server closed first fails at once, and the call is sent
/// again on a new one (RetryInterceptor).
const idleConnection = Duration(seconds: 60);

/// Connections from one pool, through one [DnsCache].
HttpClientAdapter sharedHttpAdapter() {
  final dns = DnsCache();
  return IOHttpClientAdapter(
    createHttpClient: () => HttpClient()
      ..idleTimeout = idleConnection
      ..connectionFactory = (uri, proxyHost, proxyPort) async =>
          connectThrough(dns, uri),
  );
}
