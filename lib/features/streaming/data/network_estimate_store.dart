import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/failure.dart';
import '../../../core/log.dart';
import '../../../core/storage.dart';
import '../../../core/theme/appearance.dart';
import '../../auth/application/auth_controller.dart';
import '../domain/bitrate.dart';
import '../domain/network_estimate.dart';

final networkEstimateStoreProvider = Provider<NetworkEstimateStore>(
  (ref) => NetworkEstimateStore(
    ref.watch(appFilesStoreProvider),
    address:
        ref.watch(
          authControllerProvider.select((a) => a.value?.session?.server.url),
        ) ??
        '',
  ),
);

/// Keeps the last estimate of the network to a server, on this device. By
/// the server's address, not its id: at home and from outside, the same
/// server is at the end of two different networks.
class NetworkEstimateStore {
  const NetworkEstimateStore(this._store, {required this.address});

  static const key = 'network';

  final KeyValueStore _store;
  final String address;

  Future<NetworkEstimate?> read() async => switch ((await _all())[address]) {
    {'bitsPerSecond': final int bits, 'at': final int at} => NetworkEstimate(
      Bitrate(bits),
      at: DateTime.fromMillisecondsSinceEpoch(at),
    ),
    _ => null,
  };

  /// Best effort: without it the network is only measured again.
  Future<void> write(NetworkEstimate estimate) async {
    final all = await _all();
    all[address] = {
      'bitsPerSecond': estimate.measured.bitsPerSecond,
      'at': estimate.at.millisecondsSinceEpoch,
    };
    try {
      await _store.write(key, jsonEncode(all));
    } on StorageFailure catch (e) {
      log.warning('streaming', 'could not keep the network estimate', e);
    }
  }

  /// Anything unreadable counts as nothing stored.
  Future<Map<String, dynamic>> _all() async {
    try {
      final stored = jsonDecode(await _store.read(key) ?? '{}');
      if (stored is Map<String, dynamic>) return stored;
    } on FormatException {
      // The next write makes it anew.
    }
    return {};
  }
}
