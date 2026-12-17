import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/input_kind.dart';

/// What a TV's remote needs from the whole app, while [child] runs with
/// one:
///
/// - The focus always shows. Flutter shows it only after a key from a
///   real keyboard: it takes keys with Android's virtual keyboard device id
///   (what `adb shell input` and some remotes send) for a touch screen's
///   soft keyboard, and a TV has no touch to fall back on.
/// - A text field's keyboard opens only when the center is pressed on it,
///   as on Android TV's own screens. Android would open it as soon as the
///   field took the focus, and the keyboard then takes the arrows: going
///   down a form through a field would land in its keys. Until then the
///   system keyboard is not the visual input control: Flutter attaches
///   fields with no keyboard (Android's TYPE_NULL), and a hardware keyboard
///   still types. The next move of the focus puts it away again, so each
///   field starts without it.
/// Before the arrows move the focus ([revealFocus]): with a remote, a
/// keyboard the center opened goes, so the field the focus lands on
/// attaches without one. (Told after the move, that field would already
/// have shown it.)
void putKeyboardAway() => _RemoteInputState._current?._putAway();

class RemoteInput extends StatefulWidget {
  const RemoteInput({super.key, required this.child});

  final Widget child;

  @override
  State<RemoteInput> createState() => _RemoteInputState();
}

class _RemoteInputState extends State<RemoteInput> {
  static final _noKeyboard = _NoKeyboard();

  bool _remote = false;

  /// The system keyboard is the visual control (the center opened it).
  bool _open = false;

  /// The one in the app, for [putKeyboardAway].
  static _RemoteInputState? _current;

  @override
  void initState() {
    super.initState();
    _current = this;
    FocusManager.instance.addListener(_putAway);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final remote = inputKind(context) == InputKind.remote;
    if (remote == _remote) return;
    _remote = remote;
    _open = false;
    FocusManager.instance.highlightStrategy = remote
        ? FocusHighlightStrategy.alwaysTraditional
        : FocusHighlightStrategy.automatic;
    if (remote) {
      TextInput.setInputControl(_noKeyboard);
    } else {
      TextInput.restorePlatformInputControl();
    }
  }

  @override
  void dispose() {
    if (_current == this) _current = null;
    FocusManager.instance.removeListener(_putAway);
    if (_remote) {
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic;
      TextInput.restorePlatformInputControl();
    }
    super.dispose();
  }

  /// The keyboard goes: before the arrows move the focus, and after any
  /// other move (a field that took the focus has attached by then, with
  /// the keyboard: this hides it).
  void _putAway() {
    if (!_remote || !_open) return;
    _open = false;
    TextInput.setInputControl(_noKeyboard);
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (!_remote ||
        event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.select) {
      return KeyEventResult.ignored;
    }
    final field = FocusManager.instance.primaryFocus?.context
        ?.findAncestorStateOfType<EditableTextState>();
    if (field == null || field.widget.readOnly) return KeyEventResult.ignored;
    _open = true;
    TextInput.restorePlatformInputControl();
    // The field is attached as one with no keyboard, and Android takes no
    // new configuration for an attached field (it has no
    // TextInput.updateConfig): it is attached again. Another connection
    // in between leaves its own one stale.
    TextInput.attach(field, field.textInputConfiguration).close();
    field.requestKeyboard();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    onKeyEvent: _onKey,
    child: widget.child,
  );
}

/// The visual input control on a TV until the center is pressed: none.
class _NoKeyboard with TextInputControl {}
