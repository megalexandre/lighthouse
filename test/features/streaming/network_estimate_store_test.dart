import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/core/storage.dart';
import 'package:lighthouse/features/streaming/data/network_estimate_store.dart';
import 'package:lighthouse/features/streaming/domain/bitrate.dart';
import 'package:lighthouse/features/streaming/domain/network_estimate.dart';

void main() {
  final estimate = NetworkEstimate(
    const Bitrate(5000000),
    at: DateTime(2026, 12, 26, 20),
  );

  test('keeps an estimate for each address', () async {
    final store = MemoryKeyValueStore();
    final home = NetworkEstimateStore(store, address: 'http://10.0.0.2:8096');
    final away = NetworkEstimateStore(store, address: 'https://media.test');
    await home.write(estimate);
    expect(await home.read(), estimate);
    expect(await away.read(), isNull);

    final slower = NetworkEstimate(const Bitrate(1000000), at: estimate.at);
    await away.write(slower);
    expect(await home.read(), estimate);
    expect(await away.read(), slower);
  });

  test('what cannot be read counts as nothing, and is written over', () async {
    for (final broken in ['{', '[]', '{"a": 3}', '{"a": {"at": "x"}}']) {
      final store = NetworkEstimateStore(
        MemoryKeyValueStore({NetworkEstimateStore.key: broken}),
        address: 'a',
      );
      expect(await store.read(), isNull, reason: broken);
      await store.write(estimate);
      expect(await store.read(), estimate, reason: broken);
    }
  });

  test('fresh for ten minutes; one from the future is not', () {
    bool after(Duration age) => estimate.isFresh(estimate.at.add(age));
    expect(after(Duration.zero), isTrue);
    expect(after(const Duration(minutes: 9)), isTrue);
    expect(after(const Duration(minutes: 10)), isFalse);
    expect(after(const Duration(minutes: -1)), isFalse);
  });
}
