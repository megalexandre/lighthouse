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
import 'package:lighthouse/features/streaming/domain/stream_health.dart';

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

  group('a stream watched as it plays', () {
    late StreamController<StreamLook> looks;
    late int changes;
    late double position;
    late double loadedTo;
    setUp(() {
      looks = StreamController(sync: true);
      changes = 0;
      position = 0;
      loadedTo = 10;
    });
    tearDown(() => unawaited(looks.close()));

    Future<void> play(int seconds, {required double loads}) async {
      for (var i = 0; i < seconds; i++) {
        loadedTo += loads;
        if (position + 1 <= loadedTo) position += 1;
        looks.add(
          StreamLook(
            position: Duration(milliseconds: (position * 1000).round()),
            loadedTo: Duration(milliseconds: (loadedTo * 1000).round()),
            duration: const Duration(hours: 1),
            playing: true,
          ),
        );
      }
      await pumpEventQueue();
    }

    Future<void> pause(int seconds) async {
      for (var i = 0; i < seconds; i++) {
        looks.add(
          const StreamLook(
            position: Duration.zero,
            loadedTo: Duration.zero,
            duration: Duration(hours: 1),
            playing: false,
          ),
        );
      }
    }

    Future<StreamingAdvisor> watching({Bitrate? limit}) async {
      final advisor = newAdvisor()..lookAtNetwork();
      await advisor.bufferFor(film);
      advisor.watch(
        looks.stream,
        bitrate: limit ?? film,
        limit: limit,
        onChange: () => changes++,
      );
      return advisor;
    }

    test('about to stop: a lower limit, that fits in what comes', () async {
      probe.speed = const Bitrate(100000000);
      final advisor = await watching();
      await play(20, loads: 1);
      expect(changes, 0);
      await play(12, loads: 0.5);
      expect(changes, 1);
      final limit = await advisor.qualityLimit(song: false);
      expect(limit!.bitrate.bitsPerSecond, closeTo(3750000, 500000));
      // The network is seen as it is now, for the buffer as well.
      expect((await advisor.bufferFor(limit.bitrate)).ahead.inMinutes, 5);
    });

    test('the next video measures again, and is not held back', () async {
      probe.speed = const Bitrate(100000000);
      final advisor = await watching();
      await play(15, loads: 0.4);
      expect(changes, 1);
      expect(probe.measured, 1);
      advisor.lookAtNetwork();
      final limit = await advisor.qualityLimit(song: false);
      expect(limit!.bitrate, const Bitrate(75000000));
      expect(probe.measured, 2);
      // A bad moment is not written down for the next start of the app.
      expect((await estimates.read())?.measured, const Bitrate(100000000));
    });

    test("a quality of the user's stays, whatever happens", () async {
      for (choice in const [
        MaximumQuality(),
        LimitedQuality(Bitrate(20000000)),
      ]) {
        looks = StreamController(sync: true);
        await watching();
        await play(40, loads: 0.3);
        expect(changes, 0);
      }
    });

    test('at the lowest there is: nothing lower to ask for', () async {
      await watching(limit: const Bitrate(420000));
      await play(40, loads: 0.3);
      expect(changes, 0);
    });

    test('after a long pause, up again if the network is better', () async {
      probe.speed = const Bitrate(4000000);
      final advisor = await watching(limit: const Bitrate(3000000));
      probe.speed = const Bitrate(100000000);
      await play(5, loads: 1);
      expect(changes, 0, reason: 'not while it plays');
      await pause(60);
      await play(1, loads: 1);
      expect(changes, 1);
      final limit = await advisor.qualityLimit(song: false);
      expect(limit!.bitrate, const Bitrate(75000000));
    });

    test('after a long pause, about the same network: left alone', () async {
      probe.speed = const Bitrate(4000000);
      await watching(limit: const Bitrate(3000000));
      probe.speed = const Bitrate(4500000);
      await pause(60);
      await play(1, loads: 1);
      expect(changes, 0);
    });

    test('after a long pause, the file as it is: nothing to gain', () async {
      probe.speed = const Bitrate(100000000);
      await watching();
      await pause(60);
      await play(1, loads: 1);
      expect(changes, 0);
      expect(probe.measured, 1);
    });
  });
}

class _SlowProbe implements NetworkProbe {
  _SlowProbe(this.answer);

  final Future<Bitrate?> answer;

  @override
  Future<Bitrate?> measure() => answer;
}
