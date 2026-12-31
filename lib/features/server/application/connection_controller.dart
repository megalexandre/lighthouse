import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/failure.dart';
import '../../../core/log.dart';
import '../../auth/application/auth_controller.dart';
import '../data/server_info.dart';
import '../data/server_repository.dart';
import 'reload.dart';

/// Whether the server answers. Offline, the app tries again on its own
/// ([retryDelay]); once the server is back, what the screens show loads
/// again (reload.dart).
@immutable
class ConnectionStatus {
  const ConnectionStatus.online() : reachable = true, attempts = 0;
  const ConnectionStatus.offline({required this.attempts}) : reachable = false;

  final bool reachable;

  /// Failed tries since the server went away.
  final int attempts;
}

/// Wait before try [attempt] (0-based): 1 s, 2 s, 4 s... up to 30 s.
Duration retryDelay(int attempt) =>
    Duration(seconds: math.min(30, math.pow(2, math.min(attempt, 5)).toInt()));

/// Where [server] answers now (see [locateServer]); null when nothing
/// does.
typedef ServerLocator = Future<ServerInfo?> Function(ServerInfo server);

final serverLocatorProvider = Provider<ServerLocator>(
  (ref) => (server) async {
    try {
      return await locateServer(
        server,
        ref.read(serverRepositoryProvider).probe,
      );
    } on Failure {
      return null;
    }
  },
);

final connectionProvider =
    NotifierProvider<ConnectionController, ConnectionStatus>(
      ConnectionController.new,
    );

class ConnectionController extends Notifier<ConnectionStatus> {
  Timer? _timer;

  /// When the server last answered a call.
  DateTime? _lastAnswer;

  /// A call failed since [_lastAnswer] and was put down to its own
  /// connection ([report]).
  bool _oneFailed = false;

  /// The probe that decides whether a call that got no answer means the
  /// server is gone ([_confirm]); one at a time.
  Future<void>? _checking;

  @override
  ConnectionStatus build() {
    ref.onDispose(() => _timer?.cancel());
    return const ConnectionStatus.online();
  }

  /// Every API call says how it went: [reachable] false only when nothing
  /// answered at all (after the call's own retries). A call that fails
  /// when the server has answered others since it was sent ([sentAt]) says
  /// nothing about the server: one stuck connection (a slow TLS handshake,
  /// a socket the network dropped) while the rest go through. A second one
  /// with no answer in between does: the calls in flight when the server
  /// goes away were all sent before its last answer. Then, as in any other
  /// case, the server is probed ([_confirm]) before the app counts it as
  /// gone.
  void report({required bool reachable, DateTime? sentAt}) {
    if (!ref.mounted) return; // a call that ended after the app scope
    if (reachable) {
      _lastAnswer = DateTime.now();
      _oneFailed = false;
      if (!state.reachable) _recovered();
    } else if (state.reachable) {
      final answered = _lastAnswer;
      if (!_oneFailed &&
          sentAt != null &&
          answered != null &&
          answered.isAfter(sentAt)) {
        _oneFailed = true;
        log.info('connection', 'one call failed while others got through');
        return;
      }
      _checking ??= _confirm().whenComplete(() => _checking = null);
    }
  }

  /// On a shaky network one call can fail while the server is there (the
  /// web client goes on working): the banner waits until a probe finds
  /// nothing either.
  Future<void> _confirm() async {
    final server = ref.read(authControllerProvider).value?.server;
    if (server == null) return;
    final asked = DateTime.now();
    log.info('connection', 'a call got no answer, checking the server');
    final found = await ref.read(serverLocatorProvider)(server);
    if (!ref.mounted || !state.reachable) return;
    final answered = _lastAnswer;
    if (found != null || (answered != null && !answered.isBefore(asked))) {
      log.info('connection', 'the server answers: not an outage');
      if (found != null && found.url != server.url) {
        await ref.read(authControllerProvider.notifier).moved(found);
        if (!ref.mounted) return;
      }
      // What failed with that call (a stop report, a reading place) goes.
      sendPending(ref);
      return;
    }
    log.warning('connection', 'server unreachable, retrying');
    state = const ConnectionStatus.offline(attempts: 0);
    _schedule();
  }

  /// The app opened and found no server: no call has to fail first.
  void startedAway() {
    if (!ref.mounted || !state.reachable) return;
    log.warning('connection', 'opened without the server, retrying');
    state = const ConnectionStatus.offline(attempts: 0);
    _schedule();
  }

  /// "Retry now": a try right away, without waiting for the timer.
  Future<void> retryNow() async {
    if (state.reachable) return;
    _timer?.cancel();
    await _probe();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer(retryDelay(state.attempts), () => unawaited(_probe()));
  }

  Future<void> _probe() async {
    final server = ref.read(authControllerProvider).value?.server;
    if (server == null) return;
    // Every address, not only the one in use: the home one may have gone
    // with the network it was on, and the fallback is there for that.
    final found = await ref.read(serverLocatorProvider)(server);
    if (!ref.mounted || state.reachable) return;
    if (found != null) {
      if (found.url != server.url) {
        await ref.read(authControllerProvider.notifier).moved(found);
        if (!ref.mounted) return;
      }
      _recovered();
    } else {
      state = ConnectionStatus.offline(attempts: state.attempts + 1);
      _schedule();
    }
  }

  void _recovered() {
    _timer?.cancel();
    log.info('connection', 'server reachable again');
    state = const ConnectionStatus.online();
  }
}
