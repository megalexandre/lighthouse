import 'package:material_ui/material_ui.dart';

/// How the sheet that turns is shown, whatever the format: the whole
/// screen, or a page's shape on the desk.
///
/// Every page has a shape: its own (a PDF's or a comic's page, an EPUB's
/// picture of a page, a double page wide) or, for an EPUB's text, the
/// sheet's, a book's shape the text is laid out for. The rules are the
/// same for all:
///
/// - With bars over the page (touch, full screen), a page about the
///   screen's shape (a phone held up) is the whole screen.
/// - A page far narrower or wider than the screen keeps its shape, on the
///   desk, as large as fits: in a sheet the screen's shape it would turn
///   from the screen's edge, away from the drawing.
/// - Text on a small screen (a phone on its side) is the whole screen: a
///   book's shape there is too narrow for lines.
/// - Two pages side by side are always an open book on the desk.
@immutable
class SheetShape {
  const SheetShape({
    required this.fills,
    required this.aspect,
    required this.textFills,
  });

  /// The page shown with one page, or each page of a spread: [screen] is
  /// the whole screen (the view the reader has), [room] the space one page
  /// gets on the desk. [ownAspect]: the page's own shape (width ÷ height),
  /// null for text, which takes the sheet's ([textAspect]). [bleed]: the
  /// reader's bars come over the page (touch, full screen). [small]: a
  /// phone's screen (compact, or short).
  factory SheetShape.of({
    required Size screen,
    required Size room,
    required double? ownAspect,
    required bool bleed,
    required bool twoPages,
    required bool small,
  }) {
    final text = textAspect(room);
    final textFills =
        bleed && !twoPages && (small || spansScreen(text, screen));
    return SheetShape(
      fills: ownAspect == null
          ? textFills
          : bleed && !twoPages && spansScreen(ownAspect, screen),
      aspect: ownAspect ?? text,
      textFills: textFills,
    );
  }

  /// The sheet is the whole screen, no desk around it.
  final bool fills;

  /// Width ÷ height of the page shown, on the desk.
  final double aspect;

  /// Whether a page of text would be the whole screen: the sheet an EPUB
  /// is laid out for, the same from page to page, whatever the page shown.
  final bool textFills;

  /// A page of text: the shape of a book's, between 0.55 and 0.72 (wide
  /// enough for comfortable lines on a phone, not a wall of text on a
  /// desktop), as large as fits in [room] (the space one page gets).
  static double textAspect(Size room) {
    if (room.isEmpty) return 2 / 3;
    return room.aspectRatio.clamp(0.55, 0.72);
  }

  /// Whether a page of [aspect], as large as fits on [screen], is nearly as
  /// wide as it: the sheet can be the whole screen, its paper a thin band
  /// beside the page.
  static bool spansScreen(double aspect, Size screen) =>
      !screen.isEmpty && aspect >= screen.aspectRatio * 0.75;

  @override
  String toString() =>
      'SheetShape(fills: $fills, aspect: $aspect, textFills: $textFills)';
}
