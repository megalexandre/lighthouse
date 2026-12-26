import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/streaming/application/network_meter.dart';
import 'package:lighthouse/features/streaming/domain/bitrate.dart';
import 'package:lighthouse/features/streaming/domain/buffer_plan.dart';
import 'package:lighthouse/features/streaming/domain/network_sample.dart';

void main() {
  const plan = BufferPlan(
    ahead: Duration(seconds: 100),
    budget: BufferBudget(aheadBytes: 1000, behindBytes: 100),
  );

  NetworkSample sample(
    int megabits, {
    int seconds = 10,
    int bytes = 100,
    bool complete = false,
  }) => NetworkSample(
    speed: Bitrate(megabits * 1000000),
    ahead: Duration(seconds: seconds),
    aheadBytes: bytes,
    complete: complete,
  );

  Bitrate? after(List<NetworkSample> samples) {
    final meter = NetworkMeter(plan);
    samples.forEach(meter.add);
    return meter.measured;
  }

  test('the average speed while the buffer fills, but for the first look', () {
    expect(
      after([sample(1), sample(30), sample(40), sample(50)]),
      const Bitrate(40000000),
    );
  });

  test('says nothing after two looks', () {
    expect(after([sample(1), sample(30), sample(40)]), isNull);
  });

  test('a full buffer says nothing of the network, and what was seen while '
      'it filled stays', () {
    final filling = [for (var i = 0; i < 4; i++) sample(400)];
    for (final full in [
      sample(7, seconds: 95),
      sample(7, bytes: 950),
      sample(0, complete: true),
    ]) {
      expect(after([full, full, full, full, full]), isNull);
      expect(after([...filling, full, full]), const Bitrate(400000000));
    }
  });

  test('filling again (after a seek) starts over', () {
    final meter = NetworkMeter(plan);
    for (var i = 0; i < 4; i++) {
      meter.add(sample(400));
    }
    meter.add(sample(7, seconds: 100));
    for (var i = 0; i < 4; i++) {
      meter.add(sample(20));
    }
    expect(meter.measured, const Bitrate(20000000));
  });

  test('follows the network: only the last ten looks count', () {
    expect(
      after([
        for (var i = 0; i < 20; i++) sample(100),
        for (var i = 0; i < 10; i++) sample(5),
      ]),
      const Bitrate(5000000),
    );
  });
}
