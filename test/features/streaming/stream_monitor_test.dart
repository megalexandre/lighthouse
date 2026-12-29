import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/streaming/application/stream_monitor.dart';
import 'package:lighthouse/features/streaming/domain/stream_health.dart';

void main() {
  late StreamMonitor monitor;
  late double position;
  late double loadedTo;
  setUp(() {
    monitor = StreamMonitor();
    position = 0;
    loadedTo = 10;
  });

  Duration seconds(double s) => Duration(milliseconds: (s * 1000).round());

  StreamHealth? look({bool playing = true, double rate = 1}) => monitor.add(
    StreamLook(
      position: seconds(position),
      loadedTo: seconds(loadedTo),
      duration: const Duration(hours: 1),
      playing: playing,
      rate: rate,
    ),
  );

  /// Plays for [length] seconds, [loads] of the media coming in each.
  StreamHealth? play(int length, {double loads = 1, double rate = 1}) {
    StreamHealth? health;
    for (var i = 0; i < length; i++) {
      loadedTo += loads;
      if (position + rate <= loadedTo) position += rate;
      health = look(rate: rate);
    }
    return health;
  }

  test('says nothing until it has watched ten seconds of playing', () {
    look();
    expect(play(10, loads: 0.5), isNull);
    expect(play(1, loads: 0.5), isNotNull);
  });

  test('how much is loaded, and how fast', () {
    look();
    final health = play(20, loads: 0.75)!;
    expect(health.loading, closeTo(0.75, 0.01));
    expect(health.ahead, seconds(5));
    expect(health.dryIn, seconds(20));
    expect(play(20, loads: 1.5)!.dryIn, isNull);
  });

  test('a converted video, in pieces of 3 s, loads evenly', () {
    look();
    for (var i = 0; i < 40; i++) {
      final health = play(1, loads: i % 3 == 0 ? 3 : 0);
      if (health != null) expect(health.loading, inInclusiveRange(0.9, 1.2));
    }
  });

  test('stopped for data still counts, slow as it is', () {
    look();
    play(12, loads: 0.2);
    expect(play(20, loads: 0.2)!.loading, closeTo(0.2, 0.01));
  });

  test('waiting for its first data does not', () {
    loadedTo = 0;
    for (var i = 0; i < 30; i++) {
      expect(look(), isNull);
    }
  });

  test('a seek, a pause and another speed start over', () {
    for (final interrupt in [
      () {
        position += 300;
        loadedTo += 300;
      },
      () => look(playing: false),
      () => look(rate: 2),
    ]) {
      look();
      expect(play(12, loads: 0.5), isNotNull);
      interrupt();
      expect(play(10, loads: 0.5), isNull);
      loadedTo = position + 10;
    }
  });

  test('loaded to its end: nothing to watch', () {
    look();
    play(12, loads: 0.5);
    loadedTo = 3600;
    expect(play(20, loads: 0), isNull);
  });

  test('back from a pause of a minute, once; not from a short one', () {
    void pause(int length) {
      for (var i = 0; i < length; i++) {
        look(playing: false);
        expect(monitor.backFromPause, isFalse);
      }
    }

    look();
    pause(59);
    play(1);
    expect(monitor.backFromPause, isFalse);
    pause(60);
    play(1);
    expect(monitor.backFromPause, isTrue);
    play(1);
    expect(monitor.backFromPause, isFalse);
  });
}
