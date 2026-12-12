import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/tizen.dart';
import '../router.dart';

/// On a Samsung TV ([tizenTvProvider]), its remote's Back while [child]
/// runs. web/tizen.js sends it as BrowserBack, a key, where Android hands
/// the app its Back as a route pop: it does what Android's does, before any
/// control sees the key. It closes what is open, else leaves the page
/// (`PopScope`s first, as the router's back button dispatcher asks), and on
/// the first screen, with nothing to leave, it closes the app.
class TizenRemote extends ConsumerStatefulWidget {
  const TizenRemote({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<TizenRemote> createState() => _TizenRemoteState();
}

class _TizenRemoteState extends ConsumerState<TizenRemote> {
  TizenTv? _tv;

  @override
  void initState() {
    super.initState();
    _tv = ref.read(tizenTvProvider);
    if (_tv != null) HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    if (_tv != null) HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    if (event.logicalKey != LogicalKeyboardKey.browserBack) return false;
    if (event is KeyDownEvent) unawaited(_back());
    return true;
  }

  /// What Android's Back reaches through `WidgetsBinding.handlePopRoute`,
  /// which here would end in `SystemNavigator.pop`: in a browser that goes
  /// back in its history, out of the app's own entries, and leaves the
  /// router with none.
  Future<void> _back() async {
    final popped = await ref.read(routerProvider).routerDelegate.popRoute();
    if (!popped && mounted) _tv?.exit();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The app's shortcuts in a browser driven by a remote (a Samsung TV):
/// Flutter's own for Android, where the arrows move the focus and the
/// center (Select) presses. A browser's would have the arrows scroll and
/// Enter press buttons only.
const remoteShortcuts = <ShortcutActivator, Intent>{
  SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
  SingleActivator(LogicalKeyboardKey.numpadEnter): ActivateIntent(),
  SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
  SingleActivator(LogicalKeyboardKey.select): ActivateIntent(),
  SingleActivator(LogicalKeyboardKey.escape): DismissIntent(),
  SingleActivator(LogicalKeyboardKey.tab): NextFocusIntent(),
  SingleActivator(LogicalKeyboardKey.tab, shift: true): PreviousFocusIntent(),
  SingleActivator(LogicalKeyboardKey.arrowLeft): DirectionalFocusIntent(
    TraversalDirection.left,
  ),
  SingleActivator(LogicalKeyboardKey.arrowRight): DirectionalFocusIntent(
    TraversalDirection.right,
  ),
  SingleActivator(LogicalKeyboardKey.arrowDown): DirectionalFocusIntent(
    TraversalDirection.down,
  ),
  SingleActivator(LogicalKeyboardKey.arrowUp): DirectionalFocusIntent(
    TraversalDirection.up,
  ),
  SingleActivator(LogicalKeyboardKey.pageUp): ScrollIntent(
    direction: AxisDirection.up,
    type: ScrollIncrementType.page,
  ),
  SingleActivator(LogicalKeyboardKey.pageDown): ScrollIntent(
    direction: AxisDirection.down,
    type: ScrollIncrementType.page,
  ),
};
