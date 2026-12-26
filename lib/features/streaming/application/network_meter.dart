import '../domain/bitrate.dart';
import '../domain/buffer_plan.dart';
import '../domain/network_sample.dart';

/// Tells the network's speed from a stream being loaded by [_plan]. Only
/// while the buffer fills: once full, data comes in as fast as it is played
/// (7 Mbps on a 400 Mbps link), which says nothing of the network.
class NetworkMeter {
  NetworkMeter(this._plan);

  /// Averages over these many samples, and says nothing under [_least].
  static const _most = 10;
  static const _least = 3;

  final BufferPlan _plan;
  final _speeds = <Bitrate>[];
  bool _wasFilling = false;

  /// The network's speed; null when too little was seen of it.
  Bitrate? get measured => _speeds.length < _least
      ? null
      : Bitrate(
          _speeds.fold(0, (sum, s) => sum + s.bitsPerSecond) ~/ _speeds.length,
        );

  void add(NetworkSample sample) {
    final filling = _isFilling(sample);
    if (filling && _wasFilling) {
      _speeds.add(sample.speed);
      if (_speeds.length > _most) _speeds.removeAt(0);
    } else if (filling) {
      // The first of a new run: its speed still averages in the time
      // before, when nothing was asked for.
      _speeds.clear();
    }
    _wasFilling = filling;
  }

  /// Clearly under both limits: close to one, loading already stops and
  /// goes.
  bool _isFilling(NetworkSample sample) =>
      !sample.complete &&
      sample.ahead < _plan.ahead * 0.9 &&
      sample.aheadBytes < _plan.budget.aheadBytes * 0.9;
}
