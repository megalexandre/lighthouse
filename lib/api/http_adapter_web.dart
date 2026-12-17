import 'package:dio/dio.dart';

/// The browser has its own pool and DNS cache.
HttpClientAdapter sharedHttpAdapter() => HttpClientAdapter();
