import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../data/highlight.dart';

/// The card's shape: a square for a feed, a tall one for stories.
enum QuoteFormat {
  square(Size(QuoteCard.width, QuoteCard.width)),
  story(Size(QuoteCard.width, QuoteCard.width * 16 / 9));

  const QuoteFormat(this.size);

  /// In logical pixels; the image is twice as big (1080 wide).
  final Size size;
}

/// How the card looks.
enum QuoteStyle {
  /// Sepia paper, as in the reader.
  paper(background: Color(0xFFF4ECD8), ink: Color(0xFF4B3A2A)),

  /// A dark card, the quote in italics.
  night(background: Color(0xFF17181B), ink: Color(0xFFECE7DF)),

  /// White paper, the passage highlighted as on the page.
  marker(background: Color(0xFFFFFFFF), ink: Color(0xFF202124)),

  /// The cover's colour (see [coverTint]), with the cover in the corner.
  cover(background: Color(0xFF24382E), ink: Color(0xFFF3EFE6));

  const QuoteStyle({required this.background, required this.ink});

  /// [cover]'s is the one for a book without a cover.
  final Color background;
  final Color ink;
}

/// What a card says, also as text: the quote, then its book.
String quoteText(String quote, String title, List<String> authors) {
  final by = [title, if (authors.isNotEmpty) authors.join(', ')].join(', ');
  return '“${quote.trim()}”\n— $by';
}

/// A passage of a book as an image to share: the quote, the reader's note
/// on it, the book's title and authors. Laid out at [QuoteFormat.size], the
/// same whatever the screen, so the image is too.
class QuoteCard extends StatelessWidget {
  const QuoteCard({
    super.key,
    required this.quote,
    required this.title,
    this.authors = const [],
    this.note = '',
    this.format = QuoteFormat.square,
    this.style = QuoteStyle.paper,
    this.color = HighlightColor.yellow,
    this.cover,
    this.brand = true,
  });

  static const width = 540.0;

  /// Past it the quote is cut, at a word, with an ellipsis.
  static const longest = 480;

  final String quote;
  final String title;
  final List<String> authors;

  /// Empty: none shown.
  final String note;
  final QuoteFormat format;
  final QuoteStyle style;

  /// The highlight's: the big quote mark, the marker's fill.
  final HighlightColor color;

  /// The book's cover, for [QuoteStyle.cover]; null when it has none.
  final ui.Image? cover;

  /// Whether the app's name is in the corner.
  final bool brand;

  static const _serif = 'Literata';
  static const _sans = 'Noto Sans';

  /// [quote] on one line, cut past [longest].
  static String shortened(String quote) {
    final text = quote.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.length <= longest) return text;
    final cut = text.lastIndexOf(' ', longest);
    final kept = text.substring(0, cut > 0 ? cut : longest);
    return '${kept.replaceAll(RegExp(r'[\s,;:.]+$'), '')}…';
  }

  /// The type size a quote of [length] characters starts from; it shrinks
  /// further when it does not fit (see [_Quote]).
  static double startSize(int length, {required bool story}) {
    final size = switch (length) {
      < 60 => 38.0,
      < 140 => 28.0,
      < 260 => 22.0,
      _ => 18.0,
    };
    return story ? size * 1.22 : size;
  }

  @override
  Widget build(BuildContext context) {
    final story = format == QuoteFormat.story;
    final paper = style == QuoteStyle.cover && cover != null
        ? coverTint(cover!)
        : style.background;
    final ink = style.ink;
    final muted = Color.lerp(
      ink,
      paper,
      style == QuoteStyle.marker ? 0.3 : 0.25,
    )!;
    final rule = ink.withValues(
      alpha: style == QuoteStyle.marker ? 0.16 : 0.22,
    );
    final text = shortened(quote);
    final mark = switch (style) {
      QuoteStyle.paper => _deep(color),
      QuoteStyle.night => color.color,
      QuoteStyle.marker => null,
      QuoteStyle.cover => ink.withValues(alpha: 0.45),
    };
    final hasNote = note.trim().isNotEmpty;
    return SizedBox.fromSize(
      size: format.size,
      child: ColoredBox(
        color: paper,
        child: Padding(
          padding: story
              ? const EdgeInsets.fromLTRB(52, 72, 52, 56)
              : const EdgeInsets.fromLTRB(48, 44, 48, 36),
          child: DefaultTextStyle(
            style: TextStyle(fontFamily: _sans, color: ink),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (style == QuoteStyle.marker)
                  Container(
                    padding: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: rule)),
                    ),
                    child: Text(
                      title.toUpperCase(),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: _serif,
                        fontSize: 12,
                        letterSpacing: 1.7,
                        color: muted,
                      ),
                    ),
                  ),
                if (mark != null)
                  SizedBox(
                    height: story ? 96 : 64,
                    child: Text(
                      '“',
                      style: TextStyle(
                        fontFamily: _serif,
                        fontWeight: FontWeight.w700,
                        fontSize: story ? 140 : 104,
                        height: 0.95,
                        color: mark,
                      ),
                    ),
                  ),
                Expanded(
                  child: _Quote(
                    text: style == QuoteStyle.marker ? text : '$text”',
                    start:
                        startSize(text.length, story: story) *
                        (hasNote ? 0.9 : 1),
                    italic: style == QuoteStyle.night,
                    fill: style == QuoteStyle.marker ? _fill(color) : null,
                    note: hasNote
                        ? _Note(
                            label: context.l10n.quoteNoteLabel,
                            note: note.trim(),
                            size: story ? 18 : 14,
                            muted: muted,
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.only(top: 16),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: rule)),
                  ),
                  child: Row(
                    children: [
                      if (style == QuoteStyle.cover && cover != null) ...[
                        DecoratedBox(
                          decoration: const BoxDecoration(
                            boxShadow: [
                              BoxShadow(
                                color: Color(0x59000000),
                                blurRadius: 12,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: SizedBox(
                              width: 48,
                              height: 72,
                              child: RawImage(image: cover, fit: BoxFit.cover),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: _serif,
                                fontStyle: FontStyle.italic,
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                                height: 1.35,
                              ),
                            ),
                            if (authors.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                authors.join(', ').toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.9,
                                  color: muted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (brand) ...[
                        const SizedBox(width: 14),
                        _Brand(color: muted),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The highlight's colour, dark enough to stand on sepia.
  static Color _deep(HighlightColor color) => switch (color) {
    HighlightColor.yellow => const Color(0xFFB7860F),
    HighlightColor.red => const Color(0xFFB3261E),
    HighlightColor.blue => const Color(0xFF1565C0),
  };

  /// Under the words on white paper: as on the page, the ink still reads.
  static Color _fill(HighlightColor color) => switch (color) {
    HighlightColor.yellow => color.fill,
    _ => color.color.withValues(alpha: 0.3),
  };
}

/// A dark shade of [cover]'s average colour, for light ink to stand on.
Color coverTint(ui.Image cover) => _tints[cover] ?? const Color(0xFF24382E);

/// Filled by [measureCoverTint]: reading pixels is asynchronous, a build
/// is not.
final _tints = Expando<Color>();

/// Works out [coverTint] for [cover]; call before building a card with it.
Future<void> measureCoverTint(ui.Image cover) async {
  if (_tints[cover] != null) return;
  final data = await cover.toByteData();
  if (data == null) return;
  var r = 0.0, g = 0.0, b = 0.0, weight = 0.0;
  // Every few pixels is enough for an average, and colourful pixels count
  // more than grey ones, so a white title on a red cover gives red.
  for (var i = 0; i + 3 < data.lengthInBytes; i += 4 * 7) {
    final pr = data.getUint8(i), pg = data.getUint8(i + 1);
    final pb = data.getUint8(i + 2), pa = data.getUint8(i + 3);
    if (pa < 128) continue;
    final hi = [pr, pg, pb].reduce((a, c) => a > c ? a : c);
    final lo = [pr, pg, pb].reduce((a, c) => a < c ? a : c);
    final w = 0.15 + (hi - lo) / 255;
    r += pr * w;
    g += pg * w;
    b += pb * w;
    weight += w;
  }
  if (weight == 0) return;
  final average = Color.fromARGB(
    255,
    (r / weight).round(),
    (g / weight).round(),
    (b / weight).round(),
  );
  final hsl = HSLColor.fromColor(average);
  _tints[cover] = hsl
      .withSaturation(hsl.saturation.clamp(0, 0.45))
      .withLightness(0.2)
      .toColor();
}

/// The quote, as big as fits from [start] down, then the note under it.
class _Quote extends StatelessWidget {
  const _Quote({
    required this.text,
    required this.start,
    required this.italic,
    this.fill,
    this.note,
  });

  final String text;
  final double start;
  final bool italic;

  /// Behind the words, for the marker style.
  final Color? fill;
  final _Note? note;

  static const _gap = 28.0;

  TextStyle _style(double size) => TextStyle(
    fontFamily: QuoteCard._serif,
    fontStyle: italic ? FontStyle.italic : FontStyle.normal,
    fontSize: size,
    // With a fill, the strut spaces the lines and the text's own box stays
    // tight, so the fill is a band under each line, not one block.
    height: fill != null ? 1.25 : 1.4,
    backgroundColor: fill,
  );

  StrutStyle? _strut(double size) => fill == null
      ? null
      : StrutStyle(
          fontFamily: QuoteCard._serif,
          fontSize: size,
          height: 1.6,
          forceStrutHeight: true,
        );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scale = MediaQuery.textScalerOf(context);
      double heightOf(double size) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: _style(size)),
          strutStyle: _strut(size),
          textDirection: Directionality.of(context),
          textScaler: scale,
        )..layout(maxWidth: box.maxWidth);
        final height = painter.height;
        painter.dispose();
        return height;
      }

      final room =
          box.maxHeight -
          (note == null ? 0 : _gap + note!.heightIn(context, box.maxWidth));
      var size = start;
      while (size > 12 && heightOf(size) > room) {
        size -= 1;
      }
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(text, style: _style(size), strutStyle: _strut(size)),
          if (note case final note?) ...[const SizedBox(height: _gap), note],
        ],
      );
    },
  );
}

class _Note extends StatelessWidget {
  const _Note({
    required this.label,
    required this.note,
    required this.size,
    required this.muted,
  });

  final String label;
  final String note;
  final double size;
  final Color muted;

  static const _maxLines = 4;

  TextStyle get _labelStyle => TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w700,
    letterSpacing: 1,
    color: muted,
  );

  TextStyle _noteStyle(Color ink) => TextStyle(
    fontSize: size,
    height: 1.45,
    fontStyle: FontStyle.italic,
    color: ink.withValues(alpha: 0.86),
  );

  /// How tall it is at [width], so the quote leaves it room.
  double heightIn(BuildContext context, double width) {
    final ink = DefaultTextStyle.of(context).style.color ?? Colors.black;
    double measure(TextSpan span, {int? lines}) {
      final painter = TextPainter(
        text: span,
        maxLines: lines,
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout(maxWidth: width);
      final height = painter.height;
      painter.dispose();
      return height;
    }

    return measure(TextSpan(text: label, style: _labelStyle)) +
        6 +
        measure(
          TextSpan(text: note, style: _noteStyle(ink)),
          lines: _maxLines,
        );
  }

  @override
  Widget build(BuildContext context) {
    final ink = DefaultTextStyle.of(context).style.color ?? Colors.black;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _labelStyle),
        const SizedBox(height: 6),
        Text(
          note,
          maxLines: _maxLines,
          overflow: TextOverflow.ellipsis,
          style: _noteStyle(ink),
        ),
      ],
    );
  }
}

/// The app's name and a small lighthouse, in the corner.
class _Brand extends StatelessWidget {
  const _Brand({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      CustomPaint(size: const Size.square(14), painter: _Lighthouse(color)),
      const SizedBox(width: 5),
      Text(
        'Lighthouse',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    ],
  );
}

class _Lighthouse extends CustomPainter {
  _Lighthouse(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Offset p(double x, double y) => Offset(x * s, y * s);
    canvas
      ..drawPath(
        Path()
          ..moveTo(10 * s, 21 * s)
          ..lineTo(11 * s, 9 * s)
          ..lineTo(13 * s, 9 * s)
          ..lineTo(14 * s, 21 * s)
          ..close(),
        pen,
      )
      ..drawLine(p(7.5, 21), p(16.5, 21), pen)
      ..drawPath(
        Path()
          ..moveTo(10.5 * s, 9 * s)
          ..lineTo(10.5 * s, 6 * s)
          ..lineTo(13.5 * s, 6 * s)
          ..lineTo(13.5 * s, 9 * s),
        pen,
      )
      ..drawLine(p(12, 3.2), p(12, 4), pen)
      ..drawLine(p(5.5, 5), p(9, 6.6), pen)
      ..drawLine(p(18.5, 5), p(15, 6.6), pen);
  }

  @override
  bool shouldRepaint(_Lighthouse old) => old.color != color;
}
