import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/touch.dart';
import '../../../../l10n/l10n.dart';
import '../player_screen.dart';
import 'control_button.dart';

/// Builds row [index] of a [PanelWheel]: [near] is 1 in the slot and 0
/// from one step away; [compact] in a short panel.
typedef PanelWheelRowBuilder = Widget Function(
  BuildContext context,
  int index, {
  required double near,
  required bool compact,
  required VoidCallback onTap,
});

/// The side panel's rows (a series' episodes, a movie's chapters) as a
/// wheel, a roulette: one row at a time in the slot in the middle,
/// highlighted (larger, a play button); the others above and below,
/// smaller, fainter and tilted away. Whatever moves it (the mouse wheel, a
/// drag, the arrows, a tap on another row) rolls it by whole rows: it
/// always comes to rest with one in the slot. Only those move it: what
/// plays going on does not.
///
/// The row in the slot is picked ([onPick]) on a tap or Enter.
class PanelWheel extends StatefulWidget {
  const PanelWheel({
    super.key,
    required this.count,
    required this.initial,
    required this.header,
    required this.row,
    required this.onPick,
    required this.previousLabel,
    required this.nextLabel,
  });

  final int count;

  /// The row in the slot when it opens.
  final int initial;

  /// Above the wheel: what tells of the row in the slot ([at]); [go] rolls
  /// the wheel to another.
  final Widget Function(BuildContext context, int at, void Function(int) go)
  header;

  final PanelWheelRowBuilder row;

  /// A tap or Enter on the row in the slot.
  final void Function(int index) onPick;

  /// The mouse's buttons, rolling it by one.
  final String previousLabel;
  final String nextLabel;

  /// How long one roll takes, whatever its length.
  static const roll = Duration(milliseconds: 380);

  @override
  State<PanelWheel> createState() => _PanelWheelState();
}

class _PanelWheelState extends State<PanelWheel>
    with SingleTickerProviderStateMixin {
  /// How far each step leans away from the viewer, in radians (about 14°).
  static const _tilt = 0.24;

  /// Rows drawn on each side of the slot; further ones are not built.
  static const _reach = 4;

  /// The row the wheel is going to, or at: the one in the slot.
  late int _target = widget.initial.clamp(0, math.max(0, _last));

  /// Where the wheel is, in rows: whole at rest, between two while it
  /// rolls or follows a finger.
  late final _wheel = AnimationController.unbounded(
    vsync: this,
    value: _target.toDouble(),
  );

  final _focus = FocusNode(debugLabel: 'panel wheel');
  bool _focused = false;

  /// Where a drag started, in rows.
  double? _dragFrom;

  @override
  void dispose() {
    _wheel.dispose();
    _focus.dispose();
    super.dispose();
  }

  int get _last => widget.count - 1;

  /// Rolls to row [to] (kept within the list).
  void _go(int to) {
    final target = to.clamp(0, _last);
    setState(() => _target = target);
    if (MediaQuery.disableAnimationsOf(context)) {
      _wheel.value = target.toDouble();
    } else {
      unawaited(
        _wheel.animateTo(
          target.toDouble(),
          duration: PanelWheel.roll,
          curve: Curves.easeOutCubic,
        ),
      );
    }
  }

  /// A tap on row [i], or Enter on the slot's.
  void _pick(int i) => i == _target ? widget.onPick(i) : _go(i);

  /// One step a turn of the mouse wheel, whatever its size: a fast spin
  /// rolls many, and it never stops between two. Claimed, so it does not
  /// also reach the player (where the wheel is the volume).
  void _onSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || event.scrollDelta.dy == 0) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      _go(_target + event.scrollDelta.dy.sign.toInt());
    });
  }

  void _dragStart(DragStartDetails _) {
    _wheel.stop();
    _dragFrom = _wheel.value;
  }

  void _dragUpdate(DragUpdateDetails d, double pitch) {
    // Up to a little past the ends, which it springs back from.
    _wheel.value = (_wheel.value - d.delta.dy / pitch).clamp(-0.4, _last + 0.4);
  }

  /// Lands on a whole row: where the finger left it, carried a little
  /// further by a flick; a real drag moves at least one.
  void _dragEnd(DragEndDetails d, double pitch) {
    final from = _dragFrom ?? _wheel.value;
    _dragFrom = null;
    final carried = -(d.primaryVelocity ?? 0) / pitch * 0.12;
    var to = (_wheel.value + carried).round();
    final moved = (_wheel.value - from) * pitch;
    if (to == from.round() && moved.abs() > 16) {
      to += moved.sign.toInt();
    }
    _go(to);
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final by = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowUp => -1,
      LogicalKeyboardKey.arrowDown => 1,
      LogicalKeyboardKey.pageUp => -5,
      LogicalKeyboardKey.pageDown => 5,
      _ => null,
    };
    if (by != null) {
      _go(_target + by);
      return KeyEventResult.handled;
    }
    if (event is KeyDownEvent &&
        (event.logicalKey == LogicalKeyboardKey.enter ||
            event.logicalKey == LogicalKeyboardKey.numpadEnter ||
            event.logicalKey == LogicalKeyboardKey.space)) {
      _pick(_target);
      return KeyEventResult.handled;
    }
    // Esc and C close the panel: the player's.
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    if (widget.count == 0) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            tokens.space(4),
            0,
            tokens.space(1),
            tokens.space(1),
          ),
          child: widget.header(context, _target, _go),
        ),
        Expanded(child: _wheelArea(context)),
        // A finger drags the wheel; a mouse also has these.
        if (!isTouch(context))
          Padding(
            padding: EdgeInsets.only(bottom: tokens.space(1)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ControlButton.material(
                  key: PlayerScreen.panelPrevious,
                  material: Icons.keyboard_arrow_up,
                  label: widget.previousLabel,
                  shortcut: '↑',
                  onPressed: _target > 0 ? () => _go(_target - 1) : null,
                ),
                SizedBox(width: tokens.space(4)),
                ControlButton.material(
                  key: PlayerScreen.panelNext,
                  material: Icons.keyboard_arrow_down,
                  label: widget.nextLabel,
                  shortcut: '↓',
                  onPressed: _target < _last ? () => _go(_target + 1) : null,
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _wheelArea(BuildContext context) {
    final tokens = context.tokens;
    return LayoutBuilder(
      builder: (context, constraints) {
        // A short panel (a phone on its side) gets smaller rows.
        final compact = constraints.maxHeight < 320;
        final pitch = compact ? 76.0 : 96.0;
        final rowHeight = pitch - 8;
        final middle = constraints.maxHeight / 2;
        return Focus(
          key: PlayerScreen.panelWheel,
          focusNode: _focus,
          autofocus: true,
          onKeyEvent: _onKey,
          onFocusChange: (f) => setState(() => _focused = f),
          child: Listener(
            onPointerSignal: _onSignal,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              // Follows the finger from where it touched, not from where
              // the drag was recognised: the rows land where it lifts.
              dragStartBehavior: DragStartBehavior.down,
              onVerticalDragStart: _dragStart,
              onVerticalDragUpdate: (d) => _dragUpdate(d, pitch),
              onVerticalDragEnd: (d) => _dragEnd(d, pitch),
              child: ClipRect(
                child: AnimatedBuilder(
                  animation: _wheel,
                  builder: (context, _) {
                    final at = _wheel.value;
                    final shown = [
                      for (
                        var i = math.max(0, (at - _reach).floor());
                        i <= math.min(_last, (at + _reach).ceil());
                        i++
                      )
                        i,
                    ];
                    // The nearest drawn last, over the others.
                    shown.sort(
                      (a, b) => (b - at).abs().compareTo((a - at).abs()),
                    );
                    return Stack(
                      children: [
                        Positioned(
                          key: PlayerScreen.panelSlot,
                          left: tokens.space(2),
                          right: tokens.space(2),
                          top: middle - (rowHeight + 16) / 2,
                          height: rowHeight + 16,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: tokens.osdAccent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(
                                tokens.radiusLg,
                              ),
                              border: Border.all(
                                color: tokens.osdAccent,
                                width: _focused ? 3 : 2,
                              ),
                            ),
                          ),
                        ),
                        for (final i in shown)
                          _placed(
                            context,
                            i,
                            offset: i - at,
                            middle: middle,
                            pitch: pitch,
                            rowHeight: rowHeight,
                            compact: compact,
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Row [i], [offset] rows from the slot: further ones smaller, fainter
  /// and leaning away, as on a drum.
  Widget _placed(
    BuildContext context,
    int i, {
    required double offset,
    required double middle,
    required double pitch,
    required double rowHeight,
    required bool compact,
  }) {
    final tokens = context.tokens;
    final far = offset.abs();
    // 1 in the slot, 0 from one step away.
    final near = (1 - far).clamp(0.0, 1.0);
    final scale = far < 1
        ? lerpDouble(0.93, 1.04, near)!
        : math.max(0.7, 1 - 0.07 * far);
    final opacity = far < 1
        ? lerpDouble(0.65, 1, near)!
        : (0.85 - 0.2 * far).clamp(0.0, 1.0);
    return Positioned(
      left: tokens.space(3),
      right: tokens.space(3),
      top: middle + offset * pitch - rowHeight / 2,
      height: rowHeight,
      child: Opacity(
        opacity: opacity,
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..rotateX(-offset * _tilt)
            ..scaleByDouble(scale, scale, 1, 1),
          child: widget.row(
            context,
            i,
            near: near,
            compact: compact,
            onTap: () => _pick(i),
          ),
        ),
      ),
    );
  }
}

/// One row on a [PanelWheel]: a picture (the one playing marked over it),
/// a title, a detail ("Playing" on the one playing); in the slot ([near]
/// 1), a larger picture and a play button.
class PanelWheelRow extends StatelessWidget {
  const PanelWheelRow({
    super.key,
    required this.itemKey,
    required this.picture,
    required this.title,
    required this.detail,
    required this.playing,
    required this.near,
    required this.compact,
    required this.onTap,
  });

  final Key itemKey;
  final Widget picture;
  final String title;

  /// Under the title, unless it is the one playing.
  final String? detail;
  final bool playing;

  /// 1 in the slot, 0 from one step away.
  final double near;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final thumbWidth = compact
        ? lerpDouble(84, 96, near)!
        : lerpDouble(112, 128, near)!;
    final detail = playing ? context.l10n.playingNow : this.detail;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        key: itemKey,
        // The wheel holds the focus and the keys.
        canRequestFocus: false,
        borderRadius: BorderRadius.circular(tokens.radiusMd),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: tokens.space(2)),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(tokens.radiusSm),
                child: SizedBox(
                  width: thumbWidth,
                  height: thumbWidth * 9 / 16,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      picture,
                      if (playing)
                        ColoredBox(
                          color: Colors.black.withValues(alpha: 0.45),
                          child: Icon(
                            Icons.equalizer,
                            color: tokens.osdInk,
                            size: 24,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SizedBox(width: tokens.space(3)),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: compact ? 1 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.osdInk,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (detail != null)
                      Text(
                        detail,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: playing
                              ? tokens.osdAccent
                              : tokens.osdInkMuted,
                        ),
                      ),
                  ],
                ),
              ),
              // The slot's, unless it is the one playing.
              if (near > 0.5 && !playing)
                Padding(
                  padding: EdgeInsets.only(left: tokens.space(2)),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: tokens.osdAccent,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.play_arrow,
                      color: tokens.osdAccentInk,
                      size: 24,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
