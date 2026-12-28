import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/streaming/domain/bitrate.dart';
import 'package:lighthouse/features/streaming/domain/network_estimate.dart';
import 'package:lighthouse/features/streaming/domain/quality_choice.dart';
import 'package:lighthouse/features/streaming/domain/quality_policy.dart';

void main() {
  const policy = QualityPolicy();
  NetworkEstimate network(int bits) =>
      NetworkEstimate(Bitrate(bits), at: DateTime(2026));
  QualityLimit? automatic(int bits) =>
      policy.limitFor(const AutomaticQuality(), network: network(bits));

  test('automatic: three quarters of the network', () {
    expect(automatic(20000000), const QualityLimit.advised(Bitrate(15000000)));
  });

  test('automatic: never under the lowest quality there is', () {
    expect(automatic(100000), const QualityLimit.advised(Bitrate(420000)));
    expect(automatic(0), const QualityLimit.advised(Bitrate(420000)));
  });

  test('automatic: no limit when it would not matter, or is not known', () {
    expect(automatic(1300000000), isNotNull);
    // Past 32 bits the server refuses the request.
    expect(automatic(4000000000), isNull);
    expect(policy.limitFor(const AutomaticQuality()), isNull);
  });

  test('the network has no say in what the user chose', () {
    for (final seen in [null, network(1000000), network(400000000)]) {
      expect(policy.limitFor(const MaximumQuality(), network: seen), isNull);
      expect(
        policy.limitFor(const LimitedQuality(Bitrate(8000000)), network: seen),
        const QualityLimit.chosen(Bitrate(8000000)),
      );
    }
  });
}
