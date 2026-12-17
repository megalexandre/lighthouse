import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/l10n.dart';

/// The volume bar beside the mute button, drawn as the seek bar is (a
/// Material slider looked like another app's): `osd-track` with the level
/// in `osd-accent`, 4 px at rest; 6 px, a 14 px thumb and the level in
/// percent above it while hovered or dragged. The whole row's height grabs
/// it.
class VolumeBar extends StatefulWidget {
  const VolumeBar({
    super.key,
    required this.volume,
    required this.onChanged,
    this.width = VolumeBar.defaultWidth,
    this.height = 44,
  });

  /// 0–100.
  final double volume;
  final ValueChanged<double> onChanged;
  final double width;
  final double height;

  static const defaultWidth = 140.0;

  /// The thumb's radius, also the room kept at each end so it never
  /// sticks out.
  static const _inset = 7.0;

  @override
  State<VolumeBar> createState() => _VolumeBarState();
}

class _VolumeBarState extends State<VolumeBar> {
  bool _hovered = false;
  bool _dragging = false;

  void _setAt(double x) {
    final track = widget.width - 2 * VolumeBar._inset;
    widget.onChanged(
      ((x - VolumeBar._inset) / track * 100).clamp(0, 100).toDouble(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final active = _hovered || _dragging;
    final level = widget.volume.clamp(0, 100) / 100;
    final thumbX =
        VolumeBar._inset + (widget.width - 2 * VolumeBar._inset) * level;
    return Semantics(
      slider: true,
      label: context.l10n.volume,
      value: context.l10n.percent(widget.volume.round()),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _setAt(d.localPosition.dx),
          onHorizontalDragStart: (d) {
            setState(() => _dragging = true);
            _setAt(d.localPosition.dx);
          },
          onHorizontalDragUpdate: (d) => _setAt(d.localPosition.dx),
          onHorizontalDragEnd: (_) => setState(() => _dragging = false),
          onHorizontalDragCancel: () => setState(() => _dragging = false),
          child: SizedBox(
            width: widget.width,
            height: widget.height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _VolumePainter(
                      level: level.toDouble(),
                      active: active,
                      inset: VolumeBar._inset,
                      track: tokens.osdTrack,
                      accent: tokens.osdAccent,
                      ink: tokens.osdInk,
                    ),
                  ),
                ),
                if (active)
                  Positioned(
                    left: thumbX - 24,
                    width: 48,
                    bottom: widget.height / 2 + 10,
                    child: IgnorePointer(
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.osdSurface,
                            borderRadius: BorderRadius.circular(
                              tokens.radiusSm,
                            ),
                          ),
                          child: Text(
                            context.l10n.percent(widget.volume.round()),
                            maxLines: 1,
                            style: tokens.timecode.copyWith(
                              color: tokens.osdInk,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Turns a scroll of the wheel over [child] into a step of the volume:
/// away from you louder, towards you quieter, as in most players.
class VolumeWheel extends StatelessWidget {
  const VolumeWheel({super.key, required this.onStep, required this.child});

  /// +1 louder, −1 quieter.
  final ValueChanged<int> onStep;
  final Widget child;

  @override
  Widget build(BuildContext context) => Listener(
    onPointerSignal: (event) {
      if (event is! PointerScrollEvent || event.scrollDelta.dy == 0) return;
      // Claimed, so a scrollable around the player does not move too.
      GestureBinding.instance.pointerSignalResolver.register(
        event,
        (_) => onStep(event.scrollDelta.dy < 0 ? 1 : -1),
      );
    },
    child: child,
  );
}

class _VolumePainter extends CustomPainter {
  _VolumePainter({
    required this.level,
    required this.active,
    required this.inset,
    required this.track,
    required this.accent,
    required this.ink,
  });

  final double level;
  final bool active;
  final double inset;
  final Color track;
  final Color accent;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final h = active ? 6.0 : 4.0;
    final top = (size.height - h) / 2;
    final width = size.width - 2 * inset;
    final radius = Radius.circular(h / 2);
    canvas
      ..drawRRect(
        RRect.fromLTRBR(inset, top, inset + width, top + h, radius),
        Paint()..color = track,
      )
      ..drawRRect(
        RRect.fromLTRBR(inset, top, inset + width * level, top + h, radius),
        Paint()..color = accent,
      );
    if (active) {
      canvas.drawCircle(
        Offset(inset + width * level, size.height / 2),
        7,
        Paint()..color = ink,
      );
    }
  }

  @override
  bool shouldRepaint(_VolumePainter old) =>
      old.level != level ||
      old.active != active ||
      old.track != track ||
      old.accent != accent ||
      old.ink != ink;
}
