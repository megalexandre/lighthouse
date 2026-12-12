import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/library/presentation/item_card.dart';
import 'package:material_ui/material_ui.dart';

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
  // Apart, as on a Samsung remote.
  'Play': LogicalKeyboardKey.mediaPlay,
  'Pause': LogicalKeyboardKey.mediaPause,
  'Stop': LogicalKeyboardKey.mediaStop,
  'Fast forward': LogicalKeyboardKey.mediaFastForward,
  'Rewind': LogicalKeyboardKey.mediaRewind,
  // Android's KEYCODE_MENU, on many remotes.
  'Menu': LogicalKeyboardKey.contextMenu,
};

/// Presses [key] on the remote: one of [remoteKeys], sent as Android sends
/// it, or 'Back', which Android hands the app as a route pop (as it does
/// a phone's Back). On a Samsung TV ([samsung]) each one comes as a
/// browser's key, under the name web/tizen.js gives it: Back too, as
/// BrowserBack.
Future<void> pressOnTheRemote(
  WidgetTester tester,
  String key, {
  bool samsung = false,
}) async {
  if (samsung) {
    final logical = key == 'Back'
        ? LogicalKeyboardKey.browserBack
        : _remoteKey(key);
    await tester.sendKeyEvent(logical, platform: 'web');
  } else if (key == 'Back') {
    await tester.binding.handlePopRoute();
  } else {
    await tester.sendKeyEvent(_remoteKey(key), platform: 'android');
  }
  await tester.pumpAndSettle();
}

LogicalKeyboardKey _remoteKey(String key) =>
    remoteKeys[key] ??
    (throw ArgumentError.value(key, 'key', 'not on the remote'));

/// Holds [key] on the remote ([remoteKeys]) [long] (by default as long as
/// a long press), then lets it go. Meanwhile it repeats, as Android sends
/// a key held: after half a second, every 50 ms.
Future<void> holdOnTheRemote(
  WidgetTester tester,
  String key, {
  Duration? long,
}) async {
  final logical = remoteKeys[key]!;
  final held = long ?? kLongPressTimeout + const Duration(milliseconds: 100);
  const firstRepeat = Duration(milliseconds: 500);
  const repeat = Duration(milliseconds: 50);
  await tester.sendKeyDownEvent(logical, platform: 'android');
  var down = Duration.zero;
  var next = firstRepeat;
  while (down < held) {
    final step = held - down < repeat ? held - down : repeat;
    await tester.pump(step);
    down += step;
    if (down >= next && down < held) {
      await tester.sendKeyRepeatEvent(logical, platform: 'android');
      next += repeat;
    }
  }
  await tester.sendKeyUpEvent(logical, platform: 'android');
  await tester.pumpAndSettle();
}

/// The text, tip or item name the control with the focus shows: its own
/// texts and tips, and a card's item's name.
Set<String> focusedLabels() {
  final focused = FocusManager.instance.primaryFocus;
  // A scope (a sheet's, a drawer's) is no control, whatever it holds.
  if (focused is FocusScopeNode) return const {};
  final context = focused?.context;
  if (context == null) return const {};
  final labels = <String>{};
  void visit(Element element) {
    final widget = element.widget;
    if (widget is RichText) labels.add(widget.text.toPlainText());
    if (widget is Tooltip && widget.message != null) {
      labels.add(widget.message!);
    }
    element.visitChildren(visit);
  }

  visit(context as Element);
  context.visitAncestorElements((element) {
    final widget = element.widget;
    if (widget is Tooltip && widget.message != null) {
      labels.add(widget.message!);
    }
    if (widget is ItemCard) labels.add(widget.item.name);
    return widget is! Scrollable;
  });
  return labels;
}
