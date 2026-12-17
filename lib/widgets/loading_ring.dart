import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../core/theme/app_tokens.dart';
import '../l10n/l10n.dart';

/// The app's loading indicator, where no `Skeleton` fits (the video
/// waiting for data, a book or the player opening, a busy button): a
/// lighthouse. A lamp in the middle, a beam going round it at an even pace
/// and eight dots on the horizon that light up as the beam passes and fade
/// behind it. With [value] it is a progress ring instead, filled that far
/// (holding the player's padlock).
///
/// Beam and lit dots are `accent`, the lamp too, the dots at rest a faint
/// `ink`; over the video ([onMedia]) `osd-accent`, an `osd-ink` lamp and
/// `osd-track` dots. With animations turned off (the system's setting) the
/// beam stands still, as the skeleton's bones do.
class LoadingRing extends StatefulWidget {
  const LoadingRing({
    super.key,
    this.size = 40,
    this.strokeWidth = 3,
    this.onMedia = false,
    this.color,
    this.value,
  });

  /// Inside a button: the button's own ink.
  const LoadingRing.small({super.key, this.color})
    : size = 20,
      strokeWidth = 2,
      onMedia = false,
      value = null;

  final double size;
  final double strokeWidth;

  /// Over the video or a book's page: the player's colours.
  final bool onMedia;

  /// The arc's colour, in place of the theme's.
  final Color? color;

  /// From 0 to 1: how far the ring is filled. Null: loading.
  final double? value;

  /// One turn of the beam.
  static const period = Duration(milliseconds: 2000);

  @override
  State<LoadingRing> createState() => _LoadingRingState();
}

class _LoadingRingState extends State<LoadingRing>
    with SingleTickerProviderStateMixin {
  late final _turn = AnimationController(
    vsync: this,
    duration: LoadingRing.period,
  );

  bool get _spins =>
      widget.value == null && !MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _follow();
  }

  @override
  void didUpdateWidget(LoadingRing old) {
    super.didUpdateWidget(old);
    _follow();
  }

  void _follow() {
    if (_spins && !_turn.isAnimating) unawaited(_turn.repeat());
    if (!_spins && _turn.isAnimating) _turn.stop();
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final scheme = Theme.of(context).colorScheme;
    final arc =
        widget.color ?? (widget.onMedia ? tokens.osdAccent : scheme.primary);
    final track = widget.color != null
        ? arc.withValues(alpha: 0.24)
        : widget.onMedia
        ? tokens.osdTrack
        : scheme.onSurface.withValues(alpha: 0.12);
    final lamp = widget.onMedia && widget.color == null ? tokens.osdInk : arc;
    final ring = SizedBox.square(
      dimension: widget.size,
      child: AnimatedBuilder(
        animation: _turn,
        builder: (_, _) => CustomPaint(
          painter: _RingPainter(
            arc: arc,
            track: track,
            lamp: lamp,
            strokeWidth: widget.strokeWidth,
            value: widget.value,
            turn: _turn.value,
          ),
        ),
      ),
    );
    if (widget.value != null) return ring;
    return Semantics(
      label: context.l10n.loading,
      liveRegion: true,
      child: ExcludeSemantics(child: ring),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.arc,
    required this.track,
    required this.lamp,
    required this.strokeWidth,
    required this.value,
    required this.turn,
  });

  final Color arc;
  final Color track;
  final Color lamp;
  final double strokeWidth;
  final double? value;

  /// Where the beam is, from 0 to 1 of a turn.
  final double turn;

  static const _dots = 8;

  /// How wide the beam is.
  static const _spread = 0.4;

  /// How far behind the beam a dot is still glowing: most of a turn, so
  /// the dots read as a trail going round.
  static const _afterglow = 1.6 * math.pi;

  @override
  void paint(Canvas canvas, Size size) {
    if (value case final double value) {
      _progress(canvas, size, value);
    } else {
      _lighthouse(canvas, size);
    }
  }

  void _progress(Canvas canvas, Size size, double value) {
    final rect = (Offset.zero & size).deflate(strokeWidth / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, 2 * math.pi, false, paint..color = track);
    if (value <= 0) return;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * value.clamp(0, 1),
      false,
      paint..color = arc,
    );
  }

  void _lighthouse(Canvas canvas, Size size) {
    // Drawn on a 48 grid, the size the player uses, and scaled from there.
    final unit = size.shortestSide / 48;
    final center = size.center(Offset.zero);
    final horizon = size.shortestSide / 2 - 3 * unit;
    final head = -math.pi / 2 + 2 * math.pi * turn;

    final beam = Path()
      ..moveTo(center.dx, center.dy)
      ..arcTo(
        Rect.fromCircle(center: center, radius: horizon),
        head - _spread / 2,
        _spread,
        false,
      )
      ..close();
    canvas.drawPath(
      beam,
      Paint()
        ..shader = ui.Gradient.radial(center, horizon, [
          arc.withValues(alpha: arc.a * 0.35),
          arc.withValues(alpha: 0),
        ]),
    );

    for (var i = 0; i < _dots; i++) {
      final angle = -math.pi / 2 + 2 * math.pi * i / _dots;
      final behind = (head - angle) % (2 * math.pi);
      final glow = behind < _afterglow
          ? math.pow(1 - behind / _afterglow, 2).toDouble()
          : 0.0;
      final at = center + Offset(math.cos(angle), math.sin(angle)) * horizon;
      final radius = (1.5 + 1.2 * glow) * unit;
      if (glow > 0.02) {
        final lit = arc.withValues(alpha: arc.a * (0.2 + 0.8 * glow));
        canvas.drawCircle(
          at,
          radius * 2,
          Paint()
            ..color = arc.withValues(alpha: arc.a * 0.5 * glow)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3 * unit),
        );
        canvas.drawCircle(at, radius, Paint()..color = lit);
      } else {
        canvas.drawCircle(at, radius, Paint()..color = track);
      }
    }

    canvas
      ..drawCircle(
        center,
        5 * unit,
        Paint()
          ..color = arc.withValues(alpha: arc.a * 0.6)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4 * unit),
      )
      ..drawCircle(center, 3 * unit, Paint()..color = lamp);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.turn != turn ||
      old.value != value ||
      old.arc != arc ||
      old.track != track ||
      old.lamp != lamp ||
      old.strokeWidth != strokeWidth;
}
