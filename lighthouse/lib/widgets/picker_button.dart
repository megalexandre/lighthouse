import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'focus_ring.dart';

/// A button with the value chosen, which opens the choices in a dialog:
/// the arrows go through them, Enter or a remote's center picks, Back or
/// Esc closes. A TV's stand-in for a `DropdownMenu`, whose text field
/// keeps the arrows even closed, where a remote needs them to move on.
class PickerButton<T> extends StatelessWidget {
  const PickerButton({
    super.key,
    required this.title,
    required this.value,
    required this.options,
    required this.onSelected,
    this.styleOf,
    this.autofocus = false,
  });

  /// The dialog's title (what is chosen).
  final String title;
  final T value;

  /// Each value and its name.
  final List<(T, String)> options;
  final ValueChanged<T> onSelected;

  /// A choice's own text style (a font's name in its face).
  final TextStyle? Function(T value)? styleOf;
  final bool autofocus;

  /// A row of the dialog's list.
  static const _row = 48.0;

  String get _name =>
      options.where((o) => o.$1 == value).firstOrNull?.$2 ??
      (options.isEmpty ? '' : options.first.$2);

  Future<void> _open(BuildContext context) async {
    final chosen = await showDialog<(T,)>(
      context: context,
      builder: (context) => _PickerDialog<T>(
        title: title,
        value: value,
        options: options,
        styleOf: styleOf,
      ),
    );
    if (chosen != null && chosen.$1 != value) onSelected(chosen.$1);
  }

  @override
  Widget build(BuildContext context) => OutlinedButton(
    autofocus: autofocus,
    onPressed: () => unawaited(_open(context)),
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(0, _row),
      padding: const EdgeInsets.only(left: 16, right: 8),
      alignment: AlignmentDirectional.centerStart,
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            _name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: styleOf?.call(value),
          ),
        ),
        const Icon(Icons.arrow_drop_down),
      ],
    ),
  ).withFocusRing(context);
}

/// The choices, the one chosen checked, focused and scrolled to.
class _PickerDialog<T> extends StatefulWidget {
  const _PickerDialog({
    required this.title,
    required this.value,
    required this.options,
    required this.styleOf,
  });

  final String title;
  final T value;
  final List<(T, String)> options;
  final TextStyle? Function(T value)? styleOf;

  @override
  State<_PickerDialog<T>> createState() => _PickerDialogState<T>();
}

class _PickerDialogState<T> extends State<_PickerDialog<T>> {
  late final int _chosen = math.max(
    0,
    widget.options.indexWhere((o) => o.$1 == widget.value),
  );
  ScrollController? _scroll;

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const row = PickerButton._row;
    final media = MediaQuery.of(context);
    // Clear of the system's insets (a TV's overscan) and the dialog's own
    // title and margins.
    final room = media.size.height - media.padding.vertical - 160;
    final height = math.min(widget.options.length * row, math.max(row, room));
    // The one chosen in the middle, so it is built to take the focus.
    _scroll ??= ScrollController(
      initialScrollOffset: math.max(0, _chosen * row - (height - row) / 2),
    );
    return AlertDialog(
      title: Text(widget.title),
      contentPadding: const EdgeInsets.symmetric(vertical: 8),
      content: SizedBox(
        width: 360,
        height: height,
        child: ListView.builder(
          controller: _scroll,
          itemExtent: row,
          itemCount: widget.options.length,
          itemBuilder: (context, i) {
            final (value, name) = widget.options[i];
            final chosen = i == _chosen;
            return ListTile(
              autofocus: chosen,
              selected: chosen,
              leading: SizedBox(
                width: 24,
                child: chosen ? const Icon(Icons.check) : null,
              ),
              title: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: widget.styleOf?.call(value),
              ),
              onTap: () => Navigator.of(context).pop((value,)),
            );
          },
        ),
      ),
    );
  }
}
