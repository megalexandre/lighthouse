import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'http_adapter_io.dart'
    if (dart.library.js_interop) 'http_adapter_web.dart';

/// The one connection pool every API call goes through. One per repository
/// opened a connection each (a DNS lookup, TCP and TLS each time); on a
/// shaky network those are the calls that fail.
final httpAdapterProvider = Provider<HttpClientAdapter>((ref) {
  final adapter = sharedHttpAdapter();
  ref.onDispose(adapter.close);
  return adapter;
});
