import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The player's icons, drawn here rather than taken from Material's: one
/// family on a 24 grid, a 1.75 stroke with round ends, and solid shapes
/// only for what drives playback (play, pause, previous, next).
enum PlayerGlyph {
  play,
  pause,
  previous,
  next,
  back10,
  forward10,
  volume,
  volumeLow,
  mute,
  subtitles,
  episodes,
  chapters,
  settings,
  fullscreen,
  exitFullscreen,
  back,
  close,
  lock,
  unlock,
  floating,
  expand,
  rotate,
}

/// [glyph] at the size and colour of the surrounding [IconTheme] (an
/// [IconButton] sets both), as an [Icon] would be.
class GlyphIcon extends StatelessWidget {
  const GlyphIcon(this.glyph, {super.key, this.size, this.color});

  final PlayerGlyph glyph;
  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final side = size ?? theme.size ?? 24;
    return SizedBox.square(
      dimension: side,
      child: CustomPaint(
        painter: _GlyphPainter(
          glyph: glyph,
          color: color ?? theme.color ?? const Color(0xFFFFFFFF),
          // The "10" in the skip icons, in the app's face.
          font: DefaultTextStyle.of(context).style.fontFamily,
        ),
      ),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter({
    required this.glyph,
    required this.color,
    required this.font,
  });

  final PlayerGlyph glyph;
  final Color color;
  final String? font;

  static const _stroke = 1.75;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.shortestSide / 24);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final solid = Paint()..color = color;
    // A filled shape with its corners rounded: filled, then stroked round.
    void rounded(Path path, double corner) => canvas
      ..drawPath(path, solid)
      ..drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = corner
          ..strokeJoin = StrokeJoin.round,
      );
    Path lines(List<List<double>> polylines) {
      final p = Path();
      for (final l in polylines) {
        p.moveTo(l[0], l[1]);
        for (var i = 2; i < l.length; i += 2) {
          p.lineTo(l[i], l[i + 1]);
        }
      }
      return p;
    }

    void mirrored(void Function() draw) {
      canvas
        ..save()
        ..translate(24, 0)
        ..scale(-1, 1);
      draw();
      canvas.restore();
    }

    switch (glyph) {
      case PlayerGlyph.play:
        rounded(
          lines([
            [8, 5.5, 8, 18.5, 19.5, 12],
          ])..close(),
          2.4,
        );
      case PlayerGlyph.pause:
        for (final x in [6.0, 14.0]) {
          canvas.drawRRect(
            RRect.fromLTRBR(x, 4.5, x + 4, 19.5, const Radius.circular(1.3)),
            solid,
          );
        }
      case PlayerGlyph.previous:
        _previous(canvas, solid, rounded, lines);
      case PlayerGlyph.next:
        mirrored(() => _previous(canvas, solid, rounded, lines));
      case PlayerGlyph.back10:
        _skip(canvas, line);
        _ten(canvas);
      case PlayerGlyph.forward10:
        mirrored(() => _skip(canvas, line));
        _ten(canvas);
      case PlayerGlyph.volume || PlayerGlyph.volumeLow || PlayerGlyph.mute:
        canvas.drawPath(
          lines([
            [3.5, 9.5, 6.7, 9.5, 11, 5.8, 11, 18.2, 6.7, 14.5, 3.5, 14.5],
          ])..close(),
          line,
        );
        if (glyph == PlayerGlyph.mute) {
          canvas.drawPath(
            lines([
              [15, 9.5, 20, 14.5],
              [20, 9.5, 15, 14.5],
            ]),
            line,
          );
        } else {
          canvas.drawPath(
            Path()
              ..moveTo(14.8, 9.2)
              ..arcToPoint(
                const Offset(14.8, 14.8),
                radius: const Radius.circular(4),
              ),
            line,
          );
          if (glyph == PlayerGlyph.volume) {
            canvas.drawPath(
              Path()
                ..moveTo(17.6, 6.5)
                ..arcToPoint(
                  const Offset(17.6, 17.5),
                  radius: const Radius.circular(7.8),
                ),
              line,
            );
          }
        }
      case PlayerGlyph.subtitles:
        canvas
          ..drawRRect(
            RRect.fromLTRBR(2.8, 5, 21.2, 19, const Radius.circular(3)),
            line,
          )
          ..drawPath(
            lines([
              [6.5, 12.5, 10.5, 12.5],
              [13, 12.5, 17.5, 12.5],
              [6.5, 15.5, 13.5, 15.5],
              [16, 15.5, 17.5, 15.5],
            ]),
            line,
          );
      case PlayerGlyph.episodes:
        canvas.drawPath(
          lines([
            [3.5, 6, 16.5, 6],
            [3.5, 11, 16.5, 11],
            [3.5, 16, 10.5, 16],
          ]),
          line,
        );
        rounded(
          lines([
            [15, 14, 15, 20, 20, 17],
          ])..close(),
          1.2,
        );
      case PlayerGlyph.chapters:
        for (final y in [6.0, 12.0, 18.0]) {
          canvas.drawCircle(Offset(4.5, y), 1.1, solid);
        }
        canvas.drawPath(
          lines([
            [8.5, 6, 20, 6],
            [8.5, 12, 20, 12],
            [8.5, 18, 20, 18],
          ]),
          line,
        );
      case PlayerGlyph.settings:
        canvas
          ..drawPath(
            lines([
              [3.5, 7, 12.5, 7],
              [18.5, 7, 20.5, 7],
              [3.5, 17, 5.5, 17],
              [11.5, 17, 20.5, 17],
            ]),
            line,
          )
          ..drawCircle(const Offset(15.5, 7), 2.5, line)
          ..drawCircle(const Offset(8.5, 17), 2.5, line);
      case PlayerGlyph.fullscreen:
        _corners(canvas, line, inward: false);
      case PlayerGlyph.exitFullscreen:
        _corners(canvas, line, inward: true);
      case PlayerGlyph.back:
        canvas.drawPath(
          lines([
            [19, 12, 5, 12],
            [11, 6, 5, 12, 11, 18],
          ]),
          line,
        );
      case PlayerGlyph.close:
        canvas.drawPath(
          lines([
            [6, 6, 18, 18],
            [18, 6, 6, 18],
          ]),
          line,
        );
      case PlayerGlyph.lock || PlayerGlyph.unlock:
        canvas
          ..drawRRect(
            RRect.fromLTRBR(5, 10.5, 19, 20.5, const Radius.circular(2.5)),
            line,
          )
          ..drawCircle(const Offset(12, 15.5), 1.3, solid);
        final shackle = Path()..moveTo(8.5, 10.5);
        if (glyph == PlayerGlyph.lock) {
          shackle
            ..lineTo(8.5, 8)
            ..arcToPoint(
              const Offset(15.5, 8),
              radius: const Radius.circular(3.5),
            )
            ..lineTo(15.5, 10.5);
        } else {
          // Open: the right leg lifted out of the body.
          shackle
            ..lineTo(8.5, 7.5)
            ..arcToPoint(
              const Offset(15.4, 6.7),
              radius: const Radius.circular(3.5),
            );
        }
        canvas.drawPath(shackle, line);
      case PlayerGlyph.floating:
        canvas
          ..drawRRect(
            RRect.fromLTRBR(3, 5, 21, 19, const Radius.circular(2.5)),
            line,
          )
          ..drawRRect(
            RRect.fromLTRBR(12, 12, 18, 16.5, const Radius.circular(1)),
            solid,
          );
      case PlayerGlyph.expand:
        canvas.drawPath(
          lines([
            [14, 4, 20, 4, 20, 10],
            [20, 4, 13.5, 10.5],
            [10, 20, 4, 20, 4, 14],
            [4, 20, 10.5, 13.5],
          ]),
          line,
        );
      case PlayerGlyph.rotate:
        _rotate(canvas, line, lines);
    }
    canvas.restore();
  }

  static void _previous(
    Canvas canvas,
    Paint solid,
    void Function(Path, double) rounded,
    Path Function(List<List<double>>) lines,
  ) {
    canvas.drawRRect(
      RRect.fromLTRBR(5, 5.5, 7.2, 18.5, const Radius.circular(1.1)),
      solid,
    );
    rounded(
      lines([
        [18.5, 6.5, 18.5, 17.5, 10, 12],
      ])..close(),
      2.2,
    );
  }

  /// A phone tipped over, between two arrows turning round it.
  static void _rotate(
    Canvas canvas,
    Paint line,
    Path Function(List<List<double>>) lines,
  ) {
    canvas
      ..save()
      ..translate(12, 12)
      ..rotate(-math.pi / 4)
      ..translate(-12, -12)
      ..drawRRect(
        RRect.fromLTRBR(9, 5.5, 15, 18.5, const Radius.circular(1.8)),
        line,
      )
      ..restore();
    for (var half = 0; half < 2; half++) {
      canvas
        ..save()
        ..translate(12, 12)
        ..rotate(half * math.pi)
        ..translate(-12, -12)
        ..drawPath(
          Path()
            ..moveTo(14.3, 3.3)
            ..arcToPoint(
              const Offset(20.7, 9.7),
              radius: const Radius.circular(9),
            ),
          line,
        )
        ..drawPath(
          lines([
            [18.2, 7.8, 20.7, 9.7, 21.9, 6.9],
          ]),
          line,
        )
        ..restore();
    }
  }

  /// Three quarters of a circle and its arrowhead at the top, turning back
  /// (mirrored, on).
  static void _skip(Canvas canvas, Paint line) {
    canvas
      ..drawPath(
        Path()
          ..moveTo(12, 3.8)
          ..arcToPoint(
            const Offset(3.8, 12),
            radius: const Radius.circular(8.2),
            largeArc: true,
          ),
        line,
      )
      ..drawPath(
        Path()
          ..moveTo(14.6, 1.4)
          ..lineTo(12, 3.8)
          ..lineTo(14.6, 6.2),
        line,
      );
  }

  void _ten(Canvas canvas) {
    final text = TextPainter(
      text: TextSpan(
        text: '10',
        style: TextStyle(
          color: color,
          fontSize: 7.5,
          fontWeight: FontWeight.w700,
          fontFamily: font,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text
      ..paint(canvas, Offset(12 - text.width / 2, 12.4 - text.height / 2))
      ..dispose();
  }

  /// The four corners of a frame: pointing out (full screen) or in.
  static void _corners(Canvas canvas, Paint line, {required bool inward}) {
    const r = Radius.circular(2);
    for (var quarter = 0; quarter < 4; quarter++) {
      canvas
        ..save()
        ..translate(12, 12)
        ..rotate(quarter * math.pi / 2)
        ..translate(-12, -12);
      final corner = Path();
      if (inward) {
        corner
          ..moveTo(9, 4)
          ..lineTo(9, 7)
          ..arcToPoint(const Offset(7, 9), radius: r)
          ..lineTo(4, 9);
      } else {
        corner
          ..moveTo(4, 9)
          ..lineTo(4, 6)
          ..arcToPoint(const Offset(6, 4), radius: r)
          ..lineTo(9, 4);
      }
      canvas
        ..drawPath(corner, line)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.glyph != glyph || old.color != color || old.font != font;
}
