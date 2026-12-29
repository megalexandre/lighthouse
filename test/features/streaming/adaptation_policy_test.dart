import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/streaming/domain/adaptation_policy.dart';
import 'package:lighthouse/features/streaming/domain/bitrate.dart';
import 'package:lighthouse/features/streaming/domain/stream_health.dart';

void main() {
  const film = Bitrate(10000000);

  Bitrate? carried({
    int ahead = 5,
    double loading = 0.5,
    double rate = 1,
    Bitrate? measured,
  }) => const AdaptationPolicy().carried(
    StreamHealth(
      ahead: Duration(seconds: ahead),
      loading: loading,
      rate: rate,
    ),
    stream: film,
    measured: measured,
  );

  test('about to stop: the network carries what comes in', () {
    expect(carried(), const Bitrate(5000000));
    expect(carried(ahead: 0, loading: 0.8), const Bitrate(8000000));
  });

  test('left alone while it does well, or may still', () {
    expect(carried(loading: 1), isNull);
    expect(carried(loading: 3, ahead: 0), isNull);
    expect(carried(ahead: 15), isNull, reason: 'much is loaded');
    expect(carried(ahead: 14, loading: 0.9), isNull, reason: 'it lasts');
  });

  test('nothing comes in: a smaller stream would not either', () {
    expect(carried(ahead: 0, loading: 0), isNull);
  });

  test('goes by the measured speed when there is one', () {
    expect(carried(measured: const Bitrate(6000000)), const Bitrate(6000000));
    // A heavy scene of a film the network carries.
    expect(carried(measured: const Bitrate(20000000)), isNull);
  });

  test('played faster, it takes more', () {
    // 10 Mbps come in, and at twice the speed it needs 20.
    expect(carried(loading: 1, rate: 2), const Bitrate(5000000));
    expect(carried(loading: 2, rate: 2), isNull);
  });

  test('never under a quarter at a time', () {
    expect(carried(loading: 0.01), const Bitrate(2500000));
  });
}
