import 'dart:math' as math;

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

/// The shapes the sheet takes in a book of pictures (a comic, a PDF, an
/// EPUB's pictures of pages): one for every single page, one for every
/// double page (two scanned as one), each the median of its pages' shapes.
/// Scans are seldom cut alike, and a sheet in each page's own shape changed
/// size at every turn; in one of these two it stays still, each page
/// placed on it by [placePage]. It changes only between a single and a
/// double page.
@immutable
class BookShapes {
  const BookShapes({this.singlePage, this.doublePage});

  /// From the shapes (width ÷ height) of the pages that have their own; a
  /// page wider than tall is a double page.
  factory BookShapes.of(Iterable<double> aspects) {
    final singles = <double>[];
    final doubles = <double>[];
    for (final aspect in aspects) {
      if (!aspect.isFinite || aspect <= 0) continue;
      (aspect < 1 ? singles : doubles).add(aspect);
    }
    return BookShapes(
      singlePage: _median(singles),
      doublePage: _median(doubles),
    );
  }

  /// No pictures: each page keeps its own shape.
  static const none = BookShapes();

  /// The sheet of a single page; null when the book has none.
  final double? singlePage;

  /// The sheet of a double page; null when the book has none.
  final double? doublePage;

  /// The sheet of a page whose own shape is [aspect].
  double of(double aspect) => (aspect < 1 ? singlePage : doublePage) ?? aspect;

  static double? _median(List<double> values) {
    if (values.isEmpty) return null;
    values.sort();
    final middle = values.length ~/ 2;
    return values.length.isOdd
        ? values[middle]
        : (values[middle - 1] + values[middle]) / 2;
  }

  @override
  bool operator ==(Object other) =>
      other is BookShapes &&
      other.singlePage == singlePage &&
      other.doublePage == doublePage;

  @override
  int get hashCode => Object.hash(singlePage, doublePage);

  @override
  String toString() =>
      'BookShapes(singlePage: $singlePage, doublePage: $doublePage)';
}

/// A picture of a page's shapes, as [placePage] takes them: the book's for
/// pages like it, and its own (width ÷ height).
typedef PageShapes = ({double book, double own});

/// How much of a page's picture may be trimmed, at two opposite edges in
/// all, for it to fill the book's sheet: about the most two scans of one
/// book are cut apart, and a printer trims as much off a page's bleed.
const maxPageTrim = 0.06;

/// Where a picture of a page, its own shape [own] (width ÷ height), goes on
/// a sheet of [sheet], for a book whose pages are [book]: [clip] is the
/// book's page, as large as fits in the middle of the sheet, the same for
/// every page like it; [page] the picture, which fills it, trimmed by at
/// most [maxPageTrim], or else fits in it whole, in the middle. Every page
/// of a book then sits in one place: fitted each its own way, a page cut a
/// little wider came out a little lower, and the drawing rose and fell
/// from page to page.
({Rect page, Rect clip}) placePage(
  Size sheet, {
  required double book,
  required double own,
}) {
  final whole = Offset.zero & sheet;
  final clip = Alignment.center.inscribe(
    applyBoxFit(BoxFit.contain, Size(book, 1), sheet).destination,
    whole,
  );
  final trim = own > book ? 1 - book / own : 1 - own / book;
  // Filling: the larger of the two scales (applyBoxFit's cover gives the
  // box, the picture cut to it); fitting whole: the smaller.
  final byWidth = clip.width / own;
  final byHeight = clip.height;
  final height = trim <= maxPageTrim
      ? math.max(byWidth, byHeight)
      : math.min(byWidth, byHeight);
  final size = Size(height * own, height);
  return (page: Alignment.center.inscribe(size, clip), clip: clip);
}
