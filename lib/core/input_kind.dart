import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'log.dart';
import 'platform.dart';
import 'tizen.dart';

/// What drives the app. It decides the interaction (hover, gestures, focus,
/// the size of what is grabbed); the window's size ([WindowSize]) decides
/// the layout.
enum InputKind {
  /// A mouse and a keyboard: a desktop.
  pointer,

  /// A finger: a phone, a tablet. No hover.
  touch,

  /// A TV's remote: arrows, center, back. No pointer and no touch, so
  /// everything is reached by moving the focus.
  remote,
}

/// Whether the app runs on a TV, asked once before the first frame
/// ([isTelevision]). A TV is Android too, so the platform alone would make
/// it a touch app.
final televisionProvider = Provider<bool>((_) => false);

/// What drives the app here: a TV's remote on a TV ([InputKindScope]),
/// else it follows the platform, not the window's size: a narrow desktop
/// window still has a mouse, and a phone has no hover. Tests choose it with
/// `debugDefaultTargetPlatformOverride` (`usePhone` in the fakes) and the
/// TV with `useTv`.
InputKind inputKind(BuildContext context) {
  if (InputKindScope._television(context)) return InputKind.remote;
  return switch (Theme.of(context).platform) {
    TargetPlatform.android ||
    TargetPlatform.iOS ||
    TargetPlatform.fuchsia => InputKind.touch,
    TargetPlatform.linux ||
    TargetPlatform.macOS ||
    TargetPlatform.windows => InputKind.pointer,
  };
}

/// Whether the app is driven by touch (a phone, a tablet) instead of a mouse
/// and keyboard or a TV's remote ([inputKind]).
bool isTouch(BuildContext context) => inputKind(context) == InputKind.touch;

/// The least a touch target measures on a side (Material, Android).
const touchTarget = 48.0;

/// Gives [inputKind] the [televisionProvider], which a [BuildContext] has
/// no `ref` to read. In the app's builder, under the MaterialApp, so routes,
/// sheets and menus all see it.
class InputKindScope extends InheritedWidget {
  const InputKindScope({
    super.key,
    required this.television,
    required super.child,
  });

  final bool television;

  static bool _television(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<InputKindScope>()
          ?.television ??
      false;

  @override
  bool updateShouldNotify(InputKindScope oldWidget) =>
      television != oldWidget.television;
}

/// What a TV may hide at its edges (overscan): the margin Android TV's
/// design guidelines keep text and controls inside, 5% of a 1080p screen.
const tvOverscan = EdgeInsets.symmetric(horizontal: 48, vertical: 27);

/// On a TV, adds [tvOverscan] to what the system covers
/// (`MediaQuery.padding`), so every screen keeps clear of it as it keeps
/// clear of a phone's status bar and notch, while backgrounds (the carousel,
/// the video) still reach the edges.
class TvSafeArea extends StatelessWidget {
  const TvSafeArea({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (inputKind(context) != InputKind.remote) return child;
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        padding: media.padding + tvOverscan,
        viewPadding: media.viewPadding + tvOverscan,
      ),
      child: child,
    );
  }
}

/// Asks MainActivity.kt ("lighthouse/device") whether Android runs in TV
/// mode (`UI_MODE_TYPE_TELEVISION`); in a browser, a Samsung TV's engine
/// ([onTizen]) is one. Elsewhere, or if it cannot tell (logged), not a TV.
Future<bool> isTelevision() async {
  if (onWeb) return onTizen;
  if (!onAndroid) return false;
  try {
    return await const MethodChannel('lighthouse/device')
            .invokeMethod<bool>('television') ??
        false;
  } on PlatformException catch (e) {
    log.warning('device', 'television failed', e.message);
    return false;
  }
}

/// Whether a screen opens with the focus on its first control: on a TV,
/// where nothing else points at one. With a mouse or a finger a focused
/// control would only wear a ring nobody asked for.
///
/// Only the screen in front: one under it (the home under a library) keeps
/// building (its carousel turns, its rows load), and an `autofocus` there
/// would take the focus from the screen the user is on.
bool focusOnOpen(BuildContext context) =>
    inputKind(context) == InputKind.remote &&
    (ModalRoute.isCurrentOf(context) ?? true);
