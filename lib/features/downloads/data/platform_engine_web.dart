import 'package:dio/dio.dart';

import 'download_engine.dart';

/// A browser has none yet (O4 in docs/PLAN.md): the app offers no download
/// there (`downloadsSupportedProvider`).
DownloadEngine platformDownloadEngine(HttpClientAdapter adapter) =>
    throw UnsupportedError('no downloads in a browser');
