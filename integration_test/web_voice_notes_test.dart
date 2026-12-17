// Voice notes in the web build, in Chrome: recorded by the browser
// (MediaRecorder; Chrome's fake microphone, see tool/web_test.sh), kept in
// its IndexedDB, played from there. The menus around them are the
// desktop's (test/scenarios/reader/highlights.feature).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lighthouse/core/browser.dart';
import 'package:lighthouse/features/reader/data/voice_note.dart';

import 'support/app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('recorded, kept in the browser, played, deleted', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final recorder = container.read(noteRecorderProvider);
    final player = container.read(notePlayerProvider);
    expect(recorder, isA<BrowserNoteRecorder>());

    final name = await recorder.start();
    expect(name, endsWith('.webm')); // Opus, in Chrome.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1500)),
    );
    final length = await recorder.stop();
    expect(length, greaterThan(const Duration(seconds: 1)));

    final kept = await browserBlobs('voice-notes').read(name);
    expect(kept, isNotNull);
    // WebM starts with the EBML mark.
    expect(kept!.take(4), [0x1A, 0x45, 0xDF, 0xA3]);

    await player.play(name);
    expect(player.playing.value, name);
    // Plays to its end (1.5 s of tone), then nothing plays.
    await waitUntil(
      tester,
      () => player.playing.value == null,
      reason: 'the note to play to its end',
      timeout: const Duration(seconds: 15),
    );

    await container.read(voiceNoteRemoverProvider)(name);
    expect(await browserBlobs('voice-notes').read(name), isNull);
  });

  testWidgets('a recording cancelled leaves nothing', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final recorder = container.read(noteRecorderProvider);
    final name = await recorder.start();
    await recorder.cancel();
    expect(await browserBlobs('voice-notes').read(name), isNull);
  });
}
