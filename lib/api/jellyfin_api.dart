import 'package:dio/dio.dart';

import '../core/failure.dart';
import '../core/log.dart';
import '../core/platform.dart';
import 'auth_interceptor.dart';
import 'client_info.dart';
import 'log_interceptor.dart';
import 'retry_interceptor.dart';

/// HTTP client for one server, optionally signed in ([token]). Endpoints
/// live in extensions by area (system.dart, users.dart, items.dart...);
/// every call goes through [guard], so callers only ever see a [Failure].
///
/// A request that never reached the server is sent again
/// ([RetryInterceptor], with [retryDelays]); [retry] false turns that off,
/// for probes, which ask "does it answer now?" and have their own retries.
class JellyfinApi {
  JellyfinApi({
    required this.baseUrl,
    required this.client,
    this.token,
    HttpClientAdapter? adapter,
    bool retry = true,
    List<Duration> retryDelays = RetryInterceptor.defaultDelays,
  }) : dio = Dio(
         BaseOptions(
           baseUrl: baseUrl,
           // In a browser this one runs until the response's headers come,
           // so it holds the server's own time to answer (and the wait for
           // one of the browser's few connections): a slow answer is not a
           // missing server.
           connectTimeout: Duration(seconds: onWeb ? 30 : 10),
           receiveTimeout: const Duration(seconds: 30),
           contentType: Headers.jsonContentType,
         ),
       ) {
    dio.interceptors
      ..add(AuthInterceptor(client, token: token))
      ..add(RequestLogInterceptor());
    if (retry) dio.interceptors.add(RetryInterceptor(dio, delays: retryDelays));
    if (adapter != null) dio.httpClientAdapter = adapter;
  }

  final String baseUrl;
  final ClientInfo client;
  final String? token;
  final Dio dio;

  /// Runs [request], turning transport errors and unreadable responses into
  /// a [Failure].
  Future<T> guard<T>(Future<T> Function(Dio dio) request) async {
    try {
      return await request(dio);
    } on DioException catch (e) {
      throw _logged(_failureOf(e));
    } on TypeError catch (e) {
      // A field missing or of the wrong type in the response. (Broken JSON
      // comes as a DioException; enums read an unknown value as such.)
      throw _logged(ServerError(e.toString()));
    }
  }

  /// The screens show only a failure's plain message; its technical detail
  /// (why a response could not be read) goes to the log here.
  static Failure _logged(Failure failure) {
    if (failure.detail != null) log.warning('http', 'request failed', failure);
    return failure;
  }

  /// GET of a JSON object, parsed by [parse] (a model's fromJson). A
  /// response [parse] cannot read is a [ServerError].
  Future<T> getJson<T>(
    String path,
    T Function(Map<String, dynamic> json) parse, {
    Map<String, dynamic>? query,
  }) => guard((dio) async {
    final res = await dio.get<Object>(path, queryParameters: query);
    return parse(_object(res));
  });

  /// [getJson], and the URL that answered: where the last redirect led, or
  /// the one asked for when there was none.
  Future<(T, Uri)> getJsonFrom<T>(
    String path,
    T Function(Map<String, dynamic> json) parse,
  ) => guard((dio) async {
    final res = await dio.get<Object>(path);
    return (
      parse(_object(res)),
      res.requestOptions.uri.resolveUri(res.realUri),
    );
  });

  /// GET of a JSON array of objects, each parsed by [parse].
  Future<List<T>> getJsonList<T>(
    String path,
    T Function(Map<String, dynamic> json) parse, {
    Map<String, dynamic>? query,
  }) => guard((dio) async {
    final res = await dio.get<Object>(path, queryParameters: query);
    final data = res.data;
    if (data is! List) {
      throw ServerError('expected a JSON array, got ${data.runtimeType}');
    }
    return [for (final e in data) parse(e as Map<String, dynamic>)];
  });

  /// POST of [body], returning a JSON object parsed by [parse].
  /// [retryable]: safe to send twice (see [RetryInterceptor]).
  Future<T> postJson<T>(
    String path,
    T Function(Map<String, dynamic> json) parse, {
    Object? body,
    Map<String, dynamic>? query,
    bool retryable = false,
  }) => guard((dio) async {
    final res = await dio.post<Object>(
      path,
      data: body,
      queryParameters: query,
      options: retryable ? Options(extra: RetryInterceptor.retryable) : null,
    );
    return parse(_object(res));
  });

  /// DELETE, returning a JSON object parsed by [parse].
  Future<T> deleteJson<T>(
    String path,
    T Function(Map<String, dynamic> json) parse, {
    Map<String, dynamic>? query,
  }) => guard((dio) async {
    final res = await dio.delete<Object>(path, queryParameters: query);
    return parse(_object(res));
  });

  /// POST with no response body (204).
  /// [retryable]: safe to send twice (see [RetryInterceptor]).
  Future<void> post(String path, {Object? body, bool retryable = false}) =>
      guard(
        (dio) => dio.post<void>(
          path,
          data: body,
          options: retryable
              ? Options(extra: RetryInterceptor.retryable)
              : null,
        ),
      );

  Map<String, dynamic> _object(Response<Object> res) {
    final data = res.data;
    if (data is Map<String, dynamic>) return data;
    throw ServerError('expected a JSON object, got ${data.runtimeType}');
  }

  Failure _failureOf(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return ServerUnreachable(baseUrl);
      case DioExceptionType.badResponse:
        final status = e.response?.statusCode;
        if (status == 401) return const Unauthorized();
        return ServerError('HTTP $status', statusCode: status);
      case DioExceptionType.badCertificate:
        return const ServerError(
          'invalid TLS certificate',
          badCertificate: true,
        );
      case DioExceptionType.cancel:
        return ServerError('request cancelled');
      case DioExceptionType.transformTimeout:
        return ServerError('response took too long to decode');
      case DioExceptionType.unknown:
        if (nothingAnswered(e)) return ServerUnreachable(baseUrl);
        return ServerError(e.error?.toString() ?? e.message ?? 'unknown error');
    }
  }
}
