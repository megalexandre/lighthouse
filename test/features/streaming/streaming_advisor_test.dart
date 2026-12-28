import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/core/input_kind.dart';
import 'package:lighthouse/core/storage.dart';
import 'package:lighthouse/core/tizen.dart';
import 'package:lighthouse/features/streaming/application/streaming_advisor.dart';
import 'package:lighthouse/features/streaming/data/network_estimate_store.dart';
import 'package:lighthouse/features/streaming/data/network_probe.dart';
import 'package:lighthouse/features/streaming/domain/bitrate.dart';
import 'package:lighthouse/features/streaming/domain/buffer_plan.dart';
import 'package:lighthouse/features/streaming/domain/buffer_policy.dart';
import 'package:lighthouse/features/streaming/domain/network_estimate.dart';
import 'package:lighthouse/features/streaming/domain/network_sample.dart';
import 'package:lighthouse/features/streaming/domain/quality_choice.dart';
import 'package:lighthouse/features/streaming/domain/quality_policy.dart';

import '../../support/fakes.dart';

void main() {
  group("the device's budget:", () {
    BufferBudget budgetOn({bool television = false, TizenTv? tizen}) =>
        ProviderContainer.test(
          overrides: [
            televisionProvider.overrideWithValue(television),
            tizenTvProvider.overrideWithValue(tizen),
          ],
        ).read(bufferBudgetProvider);

    test("a desktop's (the tests run on Linux)", () {
      expect(budgetOn(), BufferBudget.desktop);
    });

    test("a TV's own, Android TV or Samsung", () {
      expect(budgetOn(television: true), BufferBudget.tv);
      expect(budgetOn(tizen: FakeTizenTv()), BufferBudget.tv);
    });
  });

  const film = Bitrate(10000000);
  late DateTime now;
  late FakeNetworkProbe probe;
  late NetworkEstimateStore estimates;
  late QualityChoice choice;

  StreamingAdvisor newAdvisor() => StreamingAdvisor(
    buffer: const BufferPolicy(BufferBudget.desktop),
    probe: probe,
    estimates: estimates,
    choice: () async => choice,
    now: () => now,
  );

  setUp(() {
    now = DateTime(2026, 12, 26, 20);
    probe = FakeNetworkProbe();
    choice = const AutomaticQuality();
    estimates = NetworkEstimateStore(MemoryKeyValueStore(), address: 'home');
  });

  Future<int> minutesAhead(StreamingAdvisor advisor, {Bitrate? of = film}) =>
      advisor.bufferFor(of).then((plan) => plan.ahead.inMinutes);

  test(
    'not asked to look at the network: two minutes, nothing measured',
    () async {
      probe.speed = const Bitrate(400000000);
      expect(await minutesAhead(newAdvisor()), 2);
      expect(probe.measured, 0);
    },
  );

  test('the plan waits for the look, and follows what it saw', () async {
    probe.speed = const Bitrate(15000000);
    final advisor = newAdvisor()..lookAtNetwork();
    expect(await minutesAhead(advisor), 5);
    // Not told the bitrate: the plan for the unknown.
    expect(await minutesAhead(advisor, of: null), 2);
  });

  test('looks once in ten minutes, over restarts too', () async {
    probe.speed = const Bitrate(15000000);
    final advisor = newAdvisor()..lookAtNetwork();
    expect(await minutesAhead(advisor), 5);
    advisor.lookAtNetwork();
    expect(await minutesAhead(newAdvisor()..lookAtNetwork()), 5);
    expect(probe.measured, 1);

    now = now.add(const Duration(minutes: 10));
    probe.speed = const Bitrate(400000000);
    expect(await minutesAhead(advisor..lookAtNetwork()), 1);
    expect(probe.measured, 2);
  });

  test('two looks at once are one', () async {
    probe.speed = film;
    final advisor = newAdvisor()
      ..lookAtNetwork()
      ..lookAtNetwork();
    await advisor.bufferFor(film);
    expect(probe.measured, 1);
  });

  test('cannot measure: an old estimate does not count', () async {
    await estimates.write(
      NetworkEstimate(
        const Bitrate(400000000),
        at: now.subtract(const Duration(hours: 1)),
      ),
    );
    expect(await minutesAhead(newAdvisor()..lookAtNetwork()), 2);
  });

  group('the quality limit', () {
    const most = QualityLimit.advised(Bitrate(15000000));

    test('automatic: waits for the look, and follows what it saw', () async {
      probe.speed = const Bitrate(20000000);
      final advisor = newAdvisor()..lookAtNetwork();
      expect(await advisor.qualityLimit(song: false), most);
    });

    test('automatic: none for a song, nor for an unknown network', () async {
      final advisor = newAdvisor()..lookAtNetwork();
      expect(await advisor.qualityLimit(song: false), isNull);
      probe.speed = const Bitrate(20000000);
      advisor.lookAtNetwork();
      expect(await advisor.qualityLimit(song: true), isNull);
      expect(await advisor.qualityLimit(song: false), most);
    });

    test("the user's own: at once, for songs too", () async {
      final network = Completer<Bitrate?>();
      final advisor = StreamingAdvisor(
        buffer: const BufferPolicy(BufferBudget.desktop),
        probe: _SlowProbe(network.future),
        estimates: estimates,
        choice: () async => choice,
        now: () => now,
      )..lookAtNetwork();
      choice = const LimitedQuality(Bitrate(4000000));
      const limit = QualityLimit.chosen(Bitrate(4000000));
      expect(await advisor.qualityLimit(song: false), limit);
      expect(await advisor.qualityLimit(song: true), limit);
      choice = const MaximumQuality();
      expect(await advisor.qualityLimit(song: false), isNull);
      network.complete(null);
    });
  });

  group('a stream that plays', () {
    late StreamController<NetworkSample> samples;
    setUp(() => samples = StreamController(sync: true));
    // Not waited for: one nobody listened to never says it is done.
    tearDown(() => unawaited(samples.close()));

    void load(int megabits) => samples.add(
      NetworkSample(
        speed: Bitrate(megabits * 1000000),
        ahead: const Duration(seconds: 5),
        aheadBytes: 1000,
      ),
    );

    test('teaches the speed the next one is planned by', () async {
      final advisor = newAdvisor();
      final plan = await advisor.bufferFor(film);
      advisor.follow(samples.stream, converted: false, plan: plan);
      for (var i = 0; i < 5; i++) {
        load(15);
      }
      expect(await minutesAhead(advisor), 5);
      expect((await estimates.read())?.measured, const Bitrate(15000000));
      // Known by now: nothing to measure.
      advisor.lookAtNetwork();
      await advisor.bufferFor(film);
      expect(probe.measured, 0);
    });

    test('is not written down at every look', () async {
      final advisor = newAdvisor();
      final plan = await advisor.bufferFor(film);
      advisor.follow(samples.stream, converted: false, plan: plan);
      for (var i = 0; i < 4; i++) {
        load(15);
      }
      await pumpEventQueue();
      load(30);
      await pumpEventQueue();
      expect((await estimates.read())?.measured, const Bitrate(15000000));
      now = now.add(const Duration(seconds: 30));
      load(30);
      await pumpEventQueue();
      expect(
        (await estimates.read())?.measured.bitsPerSecond,
        greaterThan(15000000),
      );
    });

    test('converted by the server, teaches nothing', () async {
      final advisor = newAdvisor();
      final plan = await advisor.bufferFor(null);
      expect(
        advisor.follow(samples.stream, converted: true, plan: plan),
        isNull,
      );
      expect(samples.hasListener, isFalse);
    });
  });
}

class _SlowProbe implements NetworkProbe {
  _SlowProbe(this.answer);

  final Future<Bitrate?> answer;

  @override
  Future<Bitrate?> measure() => answer;
}
