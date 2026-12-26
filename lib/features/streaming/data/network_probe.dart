import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../api/client_info.dart';
import '../../../api/http_adapter.dart';
import '../../../api/playback.dart';
import '../../../core/failure.dart';
import '../../../core/log.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/data/session.dart';
import '../../auth/data/session_client.dart';
import '../../server/application/connection_controller.dart';
import '../domain/bitrate.dart';

/// Measures the network to the server.
abstract interface class NetworkProbe {
  /// Null when it could not: playing goes on without. Never throws.
  Future<Bitrate?> measure();
}

final networkProbeProvider = Provider<NetworkProbe>((ref) {
  final session = ref.watch(
    authControllerProvider.select((auth) => auth.value?.session),
  );
  if (session == null) return const NoNetworkProbe();
  // Read now, not when a call finishes (see playbackRepositoryProvider).
  final client = ref.read(clientInfoProvider.future);
  final auth = ref.read(authControllerProvider.notifier);
  final connection = ref.read(connectionProvider.notifier);
  return JellyfinNetworkProbe(
    session,
    () => client,
    onUnauthorized: auth.sessionExpired,
    onReachability: connection.report,
    adapter: ref.read(httpAdapterProvider),
  );
});

/// Downloads random bytes from the server (its own endpoint for this) and
/// times them.
class JellyfinNetworkProbe implements NetworkProbe {
  JellyfinNetworkProbe(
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

  /// Growing, so a slow network is not kept busy, nor a fast one judged by
  /// a download too short to time.
  static const _sizes = [500 * 1000, 2 * 1000 * 1000, 10 * 1000 * 1000];

  /// A download at least this long is timed well enough.
  static const _enough = Duration(milliseconds: 400);

  /// For everything: someone waits for the video.
  static const limit = Duration(seconds: 2);

  final SessionClient _client;

  @override
  Future<Bitrate?> measure() async {
    final cancel = CancelToken();
    final timer = Timer(limit, cancel.cancel);
    _Download? longest;
    try {
      await _client.call((api) async {
        for (final size in _sizes) {
          final download = _Download();
          try {
            await api.bitrateTest(
              size,
              onReceived: download.received,
              cancel: cancel,
            );
          } finally {
            // Also one cut short by [limit]: what came was timed.
            if (download.length >= (longest?.length ?? Duration.zero)) {
              longest = download;
            }
          }
          if (cancel.isCancelled || download.length >= _enough) return;
        }
      });
    } on Failure catch (e) {
      if (!cancel.isCancelled) {
        log.info('streaming', 'could not measure the network: $e');
        return null;
      }
    } finally {
      timer.cancel();
    }
    return longest?.speed;
  }
}

/// The timing of one download, from its first bytes on: what comes before
/// (the connection, the server making the bytes) is no matter of speed.
class _Download {
  final _clock = Stopwatch()..start();
  ({Duration at, int bytes})? _first;
  ({Duration at, int bytes})? _last;

  void received(int bytes) {
    final now = (at: _clock.elapsed, bytes: bytes);
    _first ??= now;
    _last = now;
  }

  Duration get length => switch ((_first, _last)) {
    (final first?, final last?) => last.at - first.at,
    _ => Duration.zero,
  };

  /// Null when nothing came. When it all came at once (a browser tells of
  /// progress only now and then), timed from the request on: less than the
  /// network does, never more.
  Bitrate? get speed {
    final last = _last;
    if (last == null) return null;
    final (bytes, time) = length > Duration.zero
        ? (last.bytes - _first!.bytes, length)
        : (last.bytes, last.at);
    return Bitrate.bytes(
      bytes * Duration.microsecondsPerSecond ~/ max(1, time.inMicroseconds),
    );
  }
}

/// While nobody is signed in.
class NoNetworkProbe implements NetworkProbe {
  const NoNetworkProbe();

  @override
  Future<Bitrate?> measure() async => null;
}
