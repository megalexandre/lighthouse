import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/models/base_item_dto.dart';
import 'package:lighthouse/api/models/playback_report.dart';
import 'package:lighthouse/core/failure.dart';
import 'package:lighthouse/features/player/application/playback_reporter.dart';

import '../../support/fakes.dart';

void main() {
  late FakePlaybackRepository repo;
  late Duration position;
  late bool paused;

  setUp(() {
    repo = FakePlaybackRepository();
    position = Duration.zero;
    paused = false;
  });

  PlaybackStatus status() => (
    position: position,
    paused: paused,
    audioStreamIndex: 3,
    subtitleStreamIndex: null,
    volume: 80,
    muted: false,
  );

  Future<PlaybackReporter> reporter() async => PlaybackReporter(
    repo,
    await repo.prepare(TestItems.testMovie),
    status: status,
  );

  int ticks(int seconds) => seconds * 10000000;

  test('start, progress every 10 s, stop with the last position', () {
    fakeAsync((clock) {
      late PlaybackReporter r;
      reporter().then((value) => r = value);
      clock.flushMicrotasks();
      r.start();
      clock.flushMicrotasks();

      final start = repo.started.single;
      expect(start.itemId, TestItems.testMovie.id);
      expect(start.playSessionId, 'play-session');
      expect(start.playMethod, PlayMethod.directPlay);
      expect(start.positionTicks, 0);

      position = const Duration(seconds: 9);
      clock.elapse(const Duration(seconds: 9));
      expect(repo.progress, isEmpty);

      position = const Duration(seconds: 10);
      clock.elapse(const Duration(seconds: 1));
      expect(repo.progress.map((p) => p.positionTicks), [ticks(10)]);

      position = const Duration(seconds: 30);
      clock.elapse(const Duration(seconds: 20));
      expect(repo.progress, hasLength(3));

      position = const Duration(seconds: 33);
      r.stop();
      clock.flushMicrotasks();
      expect(repo.stopped.single.positionTicks, ticks(33));
      expect(repo.stopped.single.failed, isFalse);

      // No more ticks after the stop.
      clock.elapse(const Duration(minutes: 1));
      expect(repo.progress, hasLength(3));
    });
  });

  test('a pause is reported as paused, right away', () async {
    final r = await reporter();
    await r.start();
    paused = true;
    position = const Duration(seconds: 4);
    await r.progress();
    expect(repo.progress.single.isPaused, isTrue);
    expect(repo.progress.single.positionTicks, ticks(4));
    // The tracks and volume as they are now; no subtitle is -1.
    expect(repo.progress.single.audioStreamIndex, 3);
    expect(repo.progress.single.subtitleStreamIndex, -1);
    expect(repo.progress.single.volumeLevel, 80);
    await r.stop();
  });

  test('stop reports once, however often it is called', () async {
    final r = await reporter();
    await r.start();
    await Future.wait([r.stop(), r.stop()]);
    await r.stop();
    expect(repo.stopped, hasLength(1));
  });

  test('never started: nothing to stop', () async {
    final r = await reporter();
    await r.stop();
    expect(repo.stopped, isEmpty);
  });

  test('a failing report does not throw', () async {
    final failing = _FailingRepository();
    final r = PlaybackReporter(
      failing,
      await repo.prepare(TestItems.testMovie),
      status: status,
    );
    await r.start();
    await r.progress();
    await r.stop();
  });

  group('the server is away', () {
    late List<int> kept;
    setUp(() => kept = []);

    Future<PlaybackReporter> reporterOf(
      FakePlaybackRepository server, {
      bool away = false,
      BaseItemDto item = TestItems.testMovie,
    }) async => PlaybackReporter(
      server,
      await repo.prepare(item),
      status: status,
      keep: (position) async => kept.add(position),
      away: () => away,
    );

    test('found out by a report: its place is kept', () async {
      final r = await reporterOf(_FailingRepository());
      await r.start();
      position = const Duration(seconds: 10);
      await r.progress();
      position = const Duration(seconds: 12);
      await r.stop();
      expect(kept, [ticks(10), ticks(12)]);
    });

    test('known: nothing is sent, the place is kept', () async {
      final r = await reporterOf(repo, away: true);
      await r.start();
      position = const Duration(seconds: 10);
      await r.progress();
      await r.stop();
      expect(kept, [ticks(10), ticks(10)]);
      expect([...repo.started, ...repo.progress, ...repo.stopped], isEmpty);
    });

    test('a song counts from its start', () async {
      final r = await reporterOf(
        repo,
        away: true,
        item: TestItems.tracks.first,
      );
      await r.start();
      expect(kept, [0]);
      await r.stop();
    });

    test('playback that failed leaves no place', () async {
      final r = await reporterOf(repo, away: true);
      await r.start();
      await r.stop(failed: true);
      expect(kept, isEmpty);
    });
  });

  test('at the end, the stop reports the given position', () async {
    final r = await reporter();
    await r.start();
    position = Duration.zero; // mpv after EOF
    await r.stop(at: const Duration(seconds: 10));
    expect(repo.stopped.single.positionTicks, ticks(10));
  });

  test('the stop waits for a progress still on its way', () async {
    final slow = _SlowRepository();
    final r = PlaybackReporter(
      slow,
      await repo.prepare(TestItems.testMovie),
      status: status,
    );
    await r.start();
    // At the end of a stream mpv pauses and completes together.
    final paused = r.progress();
    await pumpEventQueue();
    position = Duration.zero; // mpv after EOF
    final stopped = r.stop(at: const Duration(seconds: 10));
    await pumpEventQueue();
    expect(slow.progress, hasLength(1));
    expect(slow.stopped, isEmpty);

    slow.progressDone.complete();
    await Future.wait([paused, stopped]);
    expect(slow.stopped.single.positionTicks, ticks(10));
  });

  test('a progress still waiting when the stop comes is not sent', () async {
    final slow = _SlowRepository();
    final r = PlaybackReporter(
      slow,
      await repo.prepare(TestItems.testMovie),
      status: status,
    );
    await r.start();
    final first = r.progress();
    await pumpEventQueue();
    final second = r.progress();
    final stopped = r.stop();
    slow.progressDone.complete();
    await Future.wait([first, second, stopped]);
    expect(slow.progress, hasLength(1));
    expect(slow.stopped, hasLength(1));
  });
}

/// Holds every progress report until [progressDone] completes.
class _SlowRepository extends FakePlaybackRepository {
  final progressDone = Completer<void>();

  @override
  Future<void> reportProgress(PlaybackProgressInfo info) async {
    await super.reportProgress(info);
    await progressDone.future;
  }
}

class _FailingRepository extends FakePlaybackRepository {
  @override
  Future<void> reportStart(PlaybackProgressInfo info) =>
      Future.error(const ServerUnreachable(testUrl));

  @override
  Future<void> reportProgress(PlaybackProgressInfo info) =>
      Future.error(const ServerUnreachable(testUrl));

  @override
  Future<void> reportStopped(PlaybackStopInfo info) =>
      Future.error(const ServerUnreachable(testUrl));
}
