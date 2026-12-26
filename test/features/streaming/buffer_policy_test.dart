import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/streaming/domain/bitrate.dart';
import 'package:lighthouse/features/streaming/domain/buffer_plan.dart';
import 'package:lighthouse/features/streaming/domain/buffer_policy.dart';
import 'package:lighthouse/features/streaming/domain/network_estimate.dart';

void main() {
  const policy = BufferPolicy(BufferBudget.phone);
  const film = Bitrate(10000000);

  BufferPlan on(int megabits) => policy.planFor(
    stream: film,
    network: NetworkEstimate(Bitrate(megabits * 1000000), at: DateTime(2026)),
  );

  test('nothing known of the network: two minutes, playing at once', () {
    const plan = BufferPlan(
      ahead: Duration(minutes: 2),
      budget: BufferBudget.phone,
    );
    expect(policy.planFor(), plan);
    expect(policy.planFor(stream: film), plan);
  });

  test('nothing known of the stream: the same', () {
    final network = NetworkEstimate(const Bitrate(1000000), at: DateTime(2026));
    expect(policy.planFor(network: network), policy.planFor());
    // What a server could say of a file it did not probe.
    expect(
      policy.planFor(stream: const Bitrate(0), network: network),
      policy.planFor(),
    );
  });

  test('the less the network has to spare, the more is loaded', () {
    expect(on(400).ahead, const Duration(minutes: 1));
    expect(on(40).ahead, const Duration(minutes: 1));
    expect(on(39).ahead, const Duration(minutes: 2));
    expect(on(20).ahead, const Duration(minutes: 2));
    expect(on(19).ahead, const Duration(minutes: 5));
    expect(on(13).ahead, const Duration(minutes: 5));
    expect(on(12).ahead, greaterThan(const Duration(hours: 4)));
  });

  test('a tight network loads a little before it plays', () {
    expect(on(20).startAfter, Duration.zero);
    expect(on(13).startAfter, const Duration(seconds: 5));
    expect(on(5).startAfter, const Duration(seconds: 10));
  });

  test("never past the device's budget, however slow the network", () {
    for (final megabits in [1, 12, 13, 20, 40]) {
      expect(on(megabits).budget, BufferBudget.phone);
    }
  });
}
