import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/player/data/stalled_end.dart';

void main() {
  /// A 6.023 s episode, as the browser plays its HLS transcode.
  const duration = Duration(milliseconds: 6023);

  void run(
    void Function(FakeAsync time, _Player player, List<void> ends) body,
  ) => fakeAsync((time) {
    final player = _Player();
    final ends = <void>[];
    final sub = endedOrStalled(
      player.completed.stream,
      player.buffering.stream,
      () => (
        position: player.position,
        duration: duration,
        buffering: player.waiting,
      ),
    ).listen(ends.add);
    body(time, player, ends);
    unawaited(sub.cancel());
  });

  test('waiting for ever just before the end: the end', () {
    run((time, player, ends) {
      player.wait(at: const Duration(milliseconds: 5980));
      time.elapse(const Duration(seconds: 1));
      expect(ends, isEmpty);
      time.elapse(const Duration(seconds: 1));
      expect(ends, hasLength(1));
      // Still waiting: not a second end.
      time.elapse(const Duration(seconds: 10));
      expect(ends, hasLength(1));
    });
  });

  test('waiting in the middle is only a slow network', () {
    run((time, player, ends) {
      player.wait(at: const Duration(seconds: 3));
      time.elapse(const Duration(seconds: 10));
      expect(ends, isEmpty);
    });
  });

  test('data came in time near the end: no end yet', () {
    run((time, player, ends) {
      player.wait(at: const Duration(milliseconds: 5500));
      time.elapse(const Duration(milliseconds: 500));
      player.resume();
      time.elapse(const Duration(seconds: 5));
      expect(ends, isEmpty);
    });
  });

  test("the player's own end passes through", () {
    run((time, player, ends) {
      player.completed.add(null);
      time.flushMicrotasks();
      expect(ends, hasLength(1));
    });
  });
}

class _Player {
  final completed = StreamController<void>.broadcast();
  final buffering = StreamController<bool>.broadcast();
  Duration position = Duration.zero;
  bool waiting = false;

  void wait({required Duration at}) {
    position = at;
    waiting = true;
    buffering.add(true);
  }

  void resume() {
    waiting = false;
    buffering.add(false);
  }

  void close() {
    unawaited(completed.close());
    unawaited(buffering.close());
  }
}
