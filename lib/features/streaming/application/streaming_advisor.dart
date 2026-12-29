import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/input_kind.dart';
import '../../../core/log.dart';
import '../../../core/platform.dart';
import '../../../core/tizen.dart';
import '../../settings/data/settings_repository.dart';
import '../data/network_estimate_store.dart';
import '../data/network_probe.dart';
import '../domain/adaptation_policy.dart';
import '../domain/bitrate.dart';
import '../domain/buffer_plan.dart';
import '../domain/buffer_policy.dart';
import '../domain/network_estimate.dart';
import '../domain/network_sample.dart';
import '../domain/quality_choice.dart';
import '../domain/quality_policy.dart';
import '../domain/stream_health.dart';
import 'network_meter.dart';
import 'stream_monitor.dart';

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
    this._adaptation = const AdaptationPolicy(),
    this._now = DateTime.now,
  });

  /// Between two writes of what a playing stream shows.
  static const _keepEvery = Duration(seconds: 30);

  /// A better quality has to be this many times the one playing: opening
  /// the stream again shows.
  static const _worthIt = 1.25;

  final BufferPolicy _buffer;
  final NetworkProbe _probe;
  final NetworkEstimateStore _estimates;

  /// The user's, read at each playback.
  final Future<QualityChoice> Function() _choice;
  final QualityPolicy _quality;
  final AdaptationPolicy _adaptation;
  final DateTime Function() _now;

  NetworkEstimate? _network;
  Future<void>? _looking;
  DateTime? _keptAt;

  /// The next look measures, however fresh the estimate: it is of a bad
  /// moment, or from before a long pause.
  bool _measureAgain = false;

  /// Of the stream now playing; null when it teaches nothing.
  NetworkMeter? _meter;

  /// Finds out how the network does, unless that is known from a moment
  /// ago. Returns at once; [qualityLimit] and [bufferFor] wait for it. Best
  /// called before the user plays anything.
  void lookAtNetwork() {
    _looking ??= _look().whenComplete(() => _looking = null);
  }

  Future<void> _look() async {
    if (!_measureAgain) {
      final known = _network ?? await _estimates.read();
      if (known != null && known.isFresh(_now())) {
        _network = known;
        return;
      }
    }
    _measureAgain = false;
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
    _meter = null;
    if (converted) return null;
    final meter = _meter = NetworkMeter(plan);
    return samples.listen((sample) {
      final before = meter.measured;
      meter.add(sample);
      if (meter.measured case final measured? when measured != before) {
        unawaited(_learn(measured));
      }
    });
  }

  /// Watches a playing stream of this [bitrate], asked for within [limit],
  /// until the subscription is cancelled. [onChange]: another quality would
  /// do better now, and [qualityLimit] says which. A lower one when this one
  /// is about to stop for the network; a higher one only after a long pause,
  /// since opening the stream again shows. Never when the user chose the
  /// quality.
  StreamSubscription<StreamLook> watch(
    Stream<StreamLook> looks, {
    required Bitrate? bitrate,
    required Bitrate? limit,
    required void Function() onChange,
  }) {
    final monitor = StreamMonitor();
    return looks.listen((look) {
      final health = monitor.add(look);
      if (monitor.backFromPause) unawaited(_raise(limit, onChange));
      if (health == null || bitrate == null) return;
      final carried = _adaptation.carried(
        health,
        stream: bitrate,
        measured: _meter?.measured,
      );
      if (carried == null) return;
      monitor.reset();
      unawaited(_lower(bitrate, carried, onChange));
    });
  }

  Future<void> _lower(
    Bitrate stream,
    Bitrate carried,
    void Function() onChange,
  ) async {
    final choice = await _choice();
    if (choice is! AutomaticQuality) return;
    final network = NetworkEstimate(carried, at: _now());
    final limit = _quality.limitFor(choice, network: network)?.bitrate;
    if (limit == null || limit.bitsPerSecond >= stream.bitsPerSecond) return;
    log.info(
      'streaming',
      'the network carries ${carried.megabits} of ${stream.megabits}: '
          'down to ${limit.megabits}',
    );
    _network = network;
    _measureAgain = true;
    onChange();
  }

  Future<void> _raise(Bitrate? limit, void Function() onChange) async {
    if (limit == null) return;
    final choice = await _choice();
    if (choice is! AutomaticQuality) return;
    // A converted video taught nothing of the network since.
    _measureAgain = true;
    lookAtNetwork();
    await _looking;
    final network = _network;
    if (network == null) return;
    final better = _quality.limitFor(choice, network: network)?.bitrate;
    if (better != null && better / limit < _worthIt) return;
    log.info(
      'streaming',
      'after a pause: up from ${limit.megabits} '
          'to ${better?.megabits ?? 'no limit'}',
    );
    onChange();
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
