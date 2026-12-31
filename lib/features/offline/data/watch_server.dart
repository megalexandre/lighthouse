import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../api/books.dart';
import '../../../api/client_info.dart';
import '../../../api/http_adapter.dart';
import '../../../api/items.dart';
import '../../../api/models/server_configuration.dart';
import '../../../api/models/update_user_item_data_dto.dart';
import '../../../api/models/user_item_data_dto.dart';
import '../../../api/users.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/data/session.dart';
import '../../auth/data/session_client.dart';
import '../../server/application/connection_controller.dart';
import 'watch_log.dart';

/// The server's side of the watch state. Every method throws a `Failure`.
abstract interface class WatchServer {
  /// The user's state for each of [ids]. An item the server no longer has
  /// is left out.
  Future<Map<String, UserItemDataDto>> states(List<String> ids);

  /// When a video left halfway keeps its place.
  Future<ServerConfiguration> limits();

  /// Tells it of a change made while it was away, and answers the state it
  /// has now.
  Future<UserItemDataDto> send(String itemId, WatchChange change);
}

/// Null while nobody is signed in.
final watchServerProvider = Provider<WatchServer?>((ref) {
  final session = ref.watch(
    authControllerProvider.select((auth) => auth.value?.session),
  );
  if (session == null) return null;
  // Read now, not when a call finishes (see library_repository.dart).
  final client = ref.read(clientInfoProvider.future);
  return JellyfinWatchServer(
    session,
    () => client,
    onUnauthorized: ref.read(authControllerProvider.notifier).sessionExpired,
    onReachability: ref.read(connectionProvider.notifier).report,
    adapter: ref.read(httpAdapterProvider),
  );
});

class JellyfinWatchServer implements WatchServer {
  JellyfinWatchServer(
    Session session,
    Future<ClientInfo> Function() client, {
    required void Function() onUnauthorized,
    ReachabilityListener? onReachability,
    HttpClientAdapter? adapter,
  }) : _client = SessionClient(
         session,
         client,
         onUnauthorized: onUnauthorized,
         onReachability: onReachability,
         adapter: adapter,
       );

  final SessionClient _client;

  /// Ids per request: they go in the address, which has a limit.
  static const _atOnce = 50;

  @override
  Future<Map<String, UserItemDataDto>> states(List<String> ids) async {
    final states = <String, UserItemDataDto>{};
    for (var at = 0; at < ids.length; at += _atOnce) {
      final some = ids.sublist(at, math.min(at + _atOnce, ids.length));
      final found = await _client.call(
        (api) => api.items(userId: _client.userId, ids: some, recursive: true),
      );
      for (final item in found.items) {
        states[item.id] = item.userData ?? const UserItemDataDto();
      }
    }
    return states;
  }

  @override
  Future<ServerConfiguration> limits() =>
      _client.call((api) => api.serverConfiguration());

  @override
  Future<UserItemDataDto> send(String itemId, WatchChange change) =>
      _client.call(
        (api) => api.setUserData(
          _client.userId,
          itemId,
          UpdateUserItemDataDto(
            playbackPositionTicks: change.position,
            played: change.played,
            lastPlayedDate: change.at.toUtc(),
          ),
        ),
      );
}
