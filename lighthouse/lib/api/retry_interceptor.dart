import 'dart:io';

import 'package:dio/dio.dart';

import '../core/log.dart';
import '../core/platform.dart';

/// Whether [e] means nothing answered: no connection, a dropped one, or no
/// answer in time. Not an HTTP status, a certificate or a cancel.
bool nothingAnswered(DioException e) => switch (e.type) {
  DioExceptionType.connectionTimeout ||
  DioExceptionType.sendTimeout ||
  DioExceptionType.receiveTimeout ||
  DioExceptionType.connectionError => true,
  DioExceptionType.unknown =>
    e.error is SocketException ||
        e.error is HttpException ||
        e.error is HandshakeException,
  _ => false,
};

/// Sends a request again when it never reached the server, the way a
/// browser does: on a shaky network one connection fails (a stale pooled
/// socket, a lost DNS answer, a reset) while the next one goes through.
/// Without this, one such failure put the whole app "offline".
///
/// Only requests that are safe to send twice: GET and HEAD, and a POST
/// marked [retryable] (one that only reads, or that the server takes twice
/// without harm). Add it last: every try then runs the other interceptors
/// (auth, log) once, and the last failure is the one the caller sees.
class RetryInterceptor extends Interceptor {
  RetryInterceptor(this._dio, {this.delays = defaultDelays});

  /// Waits before the 1st and 2nd extra try.
  static const defaultDelays = [
    Duration(milliseconds: 300),
    Duration(seconds: 1),
  ];

  /// Marks a POST as safe to send again: `Options(extra: retryable)`.
  static const retryable = {_retryable: true};

  static const _retryable = 'retry.retryable';
  static const _attempt = 'retry.attempt';

  final Dio _dio;
  final List<Duration> delays;

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final attempt = options.extra[_attempt] as int? ?? 0;
    if (!_safeToRepeat(options) || attempt >= _triesAfter(err)) {
      return handler.next(err);
    }
    log.info('http', 'retrying after ${err.type.name} (try ${attempt + 2})');
    await Future<void>.delayed(delays[attempt]);
    options.extra[_attempt] = attempt + 1;
    try {
      // Runs this interceptor again: it tries once more, or lets go.
      handler.resolve(await _dio.fetch<dynamic>(options));
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  /// Extra tries for [err]. A connection that failed outright is cheap to
  /// try again. One that timed out cost [BaseOptions.connectTimeout]: once
  /// more only (a DNS answer lost once), and not in a browser, where that
  /// timeout means the answer is slow, not that nothing is there. A slow
  /// answer (receive/send timeout) is not repeated: it would only wait
  /// twice.
  int _triesAfter(DioException err) => switch (err.type) {
    DioExceptionType.connectionTimeout => onWeb ? 0 : 1,
    DioExceptionType.receiveTimeout || DioExceptionType.sendTimeout => 0,
    _ => nothingAnswered(err) ? delays.length : 0,
  };

  static bool _safeToRepeat(RequestOptions options) =>
      switch (options.method.toUpperCase()) {
        'GET' || 'HEAD' => true,
        _ => options.extra[_retryable] == true,
      };
}
