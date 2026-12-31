import 'package:dio/dio.dart';

import '../../../core/platform.dart';
import 'android_download_engine.dart';
import 'dio_download_engine.dart';
import 'download_engine.dart';

/// This platform's engine. In a file of its own: background_downloader does
/// not compile for the web.
DownloadEngine platformDownloadEngine(HttpClientAdapter adapter) =>
    onAndroid ? AndroidDownloadEngine() : DioDownloadEngine(adapter: adapter);
