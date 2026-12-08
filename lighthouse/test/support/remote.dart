import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The keys of a TV's remote, by the name a step gives them. Every remote
/// has the arrows, the center and Back; some also the media keys.
const remoteKeys = {
  'Up': LogicalKeyboardKey.arrowUp,
  'Down': LogicalKeyboardKey.arrowDown,
  'Left': LogicalKeyboardKey.arrowLeft,
  'Right': LogicalKeyboardKey.arrowRight,
  // Android's DPAD_CENTER.
  'Center': LogicalKeyboardKey.select,
  'Play/Pause': LogicalKeyboardKey.mediaPlayPause,
  'Fast forward': LogicalKeyboardKey.mediaFastForward,
  'Rewind': LogicalKeyboardKey.mediaRewind,
};

/// Presses [key] on the remote: one of [remoteKeys], sent as Android sends
/// it, or 'Back', which Android hands the app as a route pop (as it does
/// a phone's Back).
Future<void> pressOnTheRemote(WidgetTester tester, String key) async {
  if (key == 'Back') {
    await tester.binding.handlePopRoute();
  } else {
    final logical = remoteKeys[key];
    if (logical == null) {
      throw ArgumentError.value(key, 'key', 'not on the remote');
    }
    await tester.sendKeyEvent(logical, platform: 'android');
  }
  await tester.pumpAndSettle();
}
