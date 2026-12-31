import 'dart:async';

import 'package:dio/dio.dart';

import '../../../api/client_info.dart';
import '../../../api/jellyfin_api.dart';
import '../../../core/failure.dart';
import 'session.dart';

/// Hears whether the server answered a call ([reachable] false: nothing
/// did) and when that call was sent.
typedef ReachabilityListener = void Function({
  required bool reachable,
  DateTime? sentAt,
});

/// Calls the API as the signed-in user. A 401 means the token was revoked
/// while the app was open: [onUnauthorized] sends the app back to login,
/// and the call still fails. [onReachability] hears after every call
/// whether the server answered (false: nothing did, or not for [patience]).
class SessionClient {
  SessionClient(
    this.session,
    Future<ClientInfo> Function() client, {
    required this.onUnauthorized,
    this.onReachability,
    HttpClientAdapter? adapter,
  }) : _api = client().then(
         (c) => JellyfinApi(
           baseUrl: session.server.url,
           client: c,
           token: session.token,
           adapter: adapter,
         ),
       );

  final Session session;
  final void Function() onUnauthorized;
  final ReachabilityListener? onReachability;
  final Future<JellyfinApi> _api;

  String get userId => session.userId;
  String get baseUrl => session.server.url;

  /// How long a call goes unanswered before the server is suspected to be
  /// away. The call waits on: a connection nobody takes only fails after
  /// two timeouts of 10 s, too long to look at an empty page.
  static const patience = Duration(seconds: 4);

  Future<T> call<T>(Future<T> Function(JellyfinApi api) request) async {
    final sentAt = DateTime.now();
    final late = Timer(
      patience,
      () => onReachability?.call(reachable: false, sentAt: sentAt),
    );
    try {
      final result = await request(await _api);
      onReachability?.call(reachable: true);
      return result;
    } on ServerUnreachable {
      onReachability?.call(reachable: false, sentAt: sentAt);
      rethrow;
    } on Unauthorized {
      onReachability?.call(reachable: true);
      onUnauthorized();
      rethrow;
    } on Failure {
      onReachability?.call(reachable: true);
      rethrow;
    } finally {
      late.cancel();
    }
  }
}
