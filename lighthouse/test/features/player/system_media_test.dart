import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/player/application/system_media.dart';
import 'package:lighthouse/features/player/data/audio_focus.dart';

import '../../support/fakes.dart';

void main() {
  // A video plays on after a call only in front: the binding says.
  TestWidgetsFlutterBinding.ensureInitialized();
  late PlayerTurns turns;
  late FakeAudioFocus focus;
  late FakeMediaControls controls;

  setUp(() {
    turns = PlayerTurns();
    focus = FakeAudioFocus();
    controls = FakeMediaControls();
  });

  SystemMedia media(FakePlayerEngine engine) => SystemMedia(
    engine,
    focus: focus,
    controls: controls,
    turns: turns,
    onNext: () async {},
    onPrevious: () async {},
    onPlay: engine.play,
  );

  test('a player that starts stops the one playing before it', () async {
    final first = FakePlayerEngine();
    final second = FakePlayerEngine();
    final a = media(first);
    final b = media(second);
    addTearDown(a.dispose);
    addTearDown(b.dispose);

    await first.play();
    await pumpEventQueue();
    expect(first.playing, isTrue);

    await second.play();
    await pumpEventQueue();
    expect(second.playing, isTrue);
    expect(first.playing, isFalse);

    // And back: the first one played again by hand stops the second.
    await first.play();
    await pumpEventQueue();
    expect(first.playing, isTrue);
    expect(second.playing, isFalse);
  });

  test('a player that was stopped does not come back after a call', () async {
    final first = FakePlayerEngine();
    final second = FakePlayerEngine();
    final a = media(first);
    final b = media(second);
    addTearDown(a.dispose);
    addTearDown(b.dispose);

    await first.play();
    await pumpEventQueue();
    await second.play();
    await pumpEventQueue();
    focus.happen(AudioFocusEvent.lostForNow);
    await pumpEventQueue();
    focus.happen(AudioFocusEvent.regained);
    await pumpEventQueue();

    expect(first.playing, isFalse);
    expect(second.playing, isTrue);
  });
}
