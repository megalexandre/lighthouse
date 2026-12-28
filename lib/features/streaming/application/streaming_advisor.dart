import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/input_kind.dart';
import '../../../core/log.dart';
import '../../../core/platform.dart';
import '../../../core/tizen.dart';
import '../../settings/data/settings_repository.dart';
import '../data/network_estimate_store.dart';
import '../data/network_probe.dart';
import '../domain/bitrate.dart';
import '../domain/buffer_plan.dart';
import '../domain/buffer_policy.dart';
import '../domain/network_estimate.dart';
import '../domain/network_sample.dart';
import '../domain/quality_choice.dart';
import '../domain/quality_policy.dart';
import 'network_meter.dart';

/// The memory this device gives to a stream. A TV first: it is Android or
/// a browser too.
final bufferBudgetProvider = Provider<BufferBudget>((ref) {
  if (ref.watch(televisionProvider) || ref.watch(tizenTvProvider) != null) {
    return BufferBudget.tv;
  }
  if (onWeb) return BufferBudget.browser;
  return onAndroid ? BufferBudget.phone : BufferBudget.desktop;
});

final streamingAdvisorProvider = Provider<StreamingAdvisor>(
  (ref) => StreamingAdvisor(
    buffer: BufferPolicy(ref.watch(bufferBudgetProvider)),
    probe: ref.watch(networkProbeProvider),
    estimates: ref.watch(networkEstimateStoreProvider),
    choice: ref.watch(settingsRepositoryProvider).quality,
  ),
);

/// Where the player asks how to stream: it knows none of the rules, and the
/// rules know nothing of it.
class StreamingAdvisor {
  StreamingAdvisor({
    required this._buffer,
    required this._probe,
    required this._estimates,
    required this._choice,
    this._quality = const QualityPolicy(),
    this._now = DateTime.now,
  });

  /// Between two writes of what a playing stream shows.
  static const _keepEvery = Duration(seconds: 30);

  final BufferPolicy _buffer;
  final NetworkProbe _probe;
  final NetworkEstimateStore _estimates;

  /// The user's, read at each playback.
  final Future<QualityChoice> Function() _choice;
  final QualityPolicy _quality;
  final DateTime Function() _now;

  NetworkEstimate? _network;
  Future<void>? _looking;
  DateTime? _keptAt;

  /// Finds out how the network does, unless that is known from a moment
  /// ago. Returns at once; [qualityLimit] and [bufferFor] wait for it. Best
  /// called before the user plays anything.
  void lookAtNetwork() {
    _looking ??= _look().whenComplete(() => _looking = null);
  }

  Future<void> _look() async {
    final known = _network ?? await _estimates.read();
    if (known != null && known.isFresh(_now())) {
      _network = known;
      return;
    }
    final measured = await _probe.measure();
    // Could not measure: an old estimate may be of another network.
    if (measured == null) {
      _network = null;
      return;
    }
    log.info('streaming', 'network: ${measured.megabits}');
    await _learn(measured);
  }

  /// The most to ask the server for; null: no limit. The network has no say
  /// in a [song]: it needs little, and should start at once.
  Future<QualityLimit?> qualityLimit({required bool song}) async {
    final choice = await _choice();
    if (choice is AutomaticQuality) {
      if (song) return null;
      await _looking;
    }
    return _quality.limitFor(choice, network: _network);
  }

  /// How much to keep loaded of a stream of this [bitrate] (null: not
  /// known).
  Future<BufferPlan> bufferFor(Bitrate? bitrate) async {
    await _looking;
    return _buffer.planFor(stream: bitrate, network: _network);
  }

  /// Learns the network's speed from a stream loading by [plan], until the
  /// subscription is cancelled. Null for one the server [converted]: it
  /// comes in as fast as the server makes it, not as fast as the network
  /// carries it.
  StreamSubscription<NetworkSample>? follow(
    Stream<NetworkSample> samples, {
    required bool converted,
    required BufferPlan plan,
  }) {
    if (converted) return null;
    final meter = NetworkMeter(plan);
    return samples.listen((sample) {
      final before = meter.measured;
      meter.add(sample);
      if (meter.measured case final measured? when measured != before) {
        unawaited(_learn(measured));
      }
    });
  }

  Future<void> _learn(Bitrate measured) async {
    final now = _now();
    final network = _network = NetworkEstimate(measured, at: now);
    final keptAt = _keptAt;
    if (keptAt != null && now.difference(keptAt).abs() < _keepEvery) return;
    _keptAt = now;
    await _estimates.write(network);
  }
}
