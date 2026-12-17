import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../core/failure.dart';
import 'book_format.dart';
import 'book_source.dart';
import 'epub/epub_book.dart';
import 'epub/epub_comic_document.dart';
import 'epub/epub_document.dart';
import 'epub/epub_layout.dart';
import 'image_size.dart';
import 'search.dart';

/// The colours a page is shown in (the reader's theme): text in [ink] on
/// [paper]. Pictures (comics, an EPUB's images) keep theirs.
@immutable
class PageColors {
  const PageColors({required this.paper, required this.ink});

  /// Black on white: pages as the file has them.
  static const plain = PageColors(
    paper: Color(0xFFFFFFFF),
    ink: Color(0xFF202124),
  );

  final Color paper;
  final Color ink;

  /// For a page drawn black on white (a PDF): white becomes [paper],
  /// black [ink], and every colour in between in proportion. Null for
  /// [plain] (nothing to change).
  ColorFilter? get recolor {
    if (this == plain) return null;
    // Out = ink + (paper − ink) × in, per channel (the bias is in 0..255).
    List<double> row(int channel, double i, double p) => [
      for (var c = 0; c < 3; c++) c == channel ? p - i : 0,
      0,
      i * 255,
    ];
    return ColorFilter.matrix([
      ...row(0, ink.r, paper.r),
      ...row(1, ink.g, paper.g),
      ...row(2, ink.b, paper.b),
      0, 0, 0, 1, 0, //
    ]);
  }

  @override
  bool operator ==(Object other) =>
      other is PageColors && other.paper == paper && other.ink == ink;

  @override
  int get hashCode => Object.hash(paper, ink);
}

/// Book characters [start] to [end] drawn over [color] (a highlight, the
/// selection); see [BookDocument.selectable].
@immutable
class PageMark {
  const PageMark(this.start, this.end, this.color, {this.badge});

  final int start;
  final int end;
  final Color color;

  /// A round button at its end (a voice note), in [color] at full
  /// strength; see [BookDocument.badgeOf].
  final PageBadge? badge;

  @override
  bool operator ==(Object other) =>
      other is PageMark &&
      other.start == start &&
      other.end == end &&
      other.color == color &&
      other.badge == badge;

  @override
  int get hashCode => Object.hash(start, end, color, badge);
}

/// What a mark's badge shows: play, or stop while it plays.
enum PageBadge { play, stop }

/// A line of a book's table of contents: [title], going to [fraction] of
/// the book (see [BookDocument.pageAt]); [depth] 0 for the top level.
@immutable
class TocEntry {
  const TocEntry(this.title, this.fraction, {this.depth = 0});

  final String title;
  final double fraction;
  final int depth;

  @override
  String toString() => '${'  ' * depth}$title @ $fraction';
}

/// An open book, page by page.
abstract interface class BookDocument {
  int get pageCount;

  /// Page [index] (0-based) in [colors], fitted to the space it gets, with
  /// [marks] under its text.
  Widget buildPage(
    int index,
    PageColors colors, {
    List<PageMark> marks = const [],
  });

  /// Page [index] in [colors] as an image about [maxSize] pixels (aspect
  /// kept), for the page-turn animation, which bends pictures, not
  /// widgets. Where the page is empty it may be transparent (the paper
  /// shows through).
  Future<ui.Image> pageImage(
    int index,
    Size maxSize,
    PageColors colors, {
    List<PageMark> marks = const [],
  });

  /// Gets page [index] ready to be shown: what its live page ([buildPage])
  /// would decode when built is decoded now, so a page turned to shows
  /// whole from its first frame.
  Future<void> warmPage(int index, BuildContext context);

  /// Whether its text can be selected and highlighted (an EPUB, whose text
  /// the reader lays out itself). The places below count characters of
  /// the book, as [PageMark] does; points are in the page's unit square,
  /// as for [linkAt].
  bool get selectable;

  /// The character at [at] on page [index] (the caret's place before it);
  /// null off the text, unless [near] (then the nearest text on the page).
  int? offsetAt(int index, Offset at, {bool near = false});

  /// The word at [at] on page [index]; null off the text.
  TextRange? wordAt(int index, Offset at);

  /// Where [range] is drawn on page [index], one box per line (none when
  /// it is not on that page).
  List<Rect> rectsOf(int index, TextRange range);

  /// The book's text in [range] (paragraphs on their own lines).
  String textOf(TextRange range);

  /// Where character [offset] is in the book, from 0 to 1 (see [pageAt]).
  double fractionAt(int offset);

  /// Where the badge of a mark over [range] is drawn on page [index]: at
  /// the end of its last line, raised a little, as a note's call; null
  /// when the range does not end on that page.
  Rect? badgeOf(int index, TextRange range);

  /// Width ÷ height of page [index]: the sheet that turns has its shape.
  double pageAspectRatio(int index);

  /// Whether page [index] has a shape of its own ([pageAspectRatio]): a
  /// PDF's or a comic's page, an EPUB's picture of a page. An EPUB's page
  /// of text has the shape of the sheet it was laid out for.
  bool pageHasOwnShape(int index);

  /// Whether the pages depend on the space they get (an EPUB): such a
  /// book has no pages until [layout], and new ones whenever the size
  /// changes. A PDF or a comic has its pages ([FixedPages]).
  bool get reflowable;

  /// Whether the book itself says it is read from right to left (a
  /// manga's ComicInfo.xml): how it opens until the user picks otherwise.
  bool get rightToLeft;

  /// Cuts the book into pages of [size] (logical pixels), its type set as
  /// [typography] says and out of the border [keepClear]. True when the
  /// pages changed.
  bool layout(Size size, EpubTypography typography, {EdgeInsets keepClear});

  /// As [layout], but a slice at a time between frames, so a long book
  /// does not hold the screen still while it is cut. The pages stay as
  /// they were until all the new ones are cut; then [beforeChange] runs,
  /// still on the old ones, and the new ones go in. Completes with whether
  /// they did (not when the book closed, or a later layout took over).
  Future<bool> layoutGradually(
    Size size,
    EpubTypography typography, {
    EdgeInsets keepClear,
    VoidCallback? beforeChange,
  });

  /// Changes whenever the pages do: pictures of the old ones are stale.
  int get layoutVersion;

  /// How far into the book page [index] starts, from 0 to 1: the place as
  /// the server keeps it, whatever the pages.
  double fractionOf(int index);

  /// The page at [fraction] of the book.
  int pageAt(double fraction);

  /// The table of contents; empty when the book has none.
  Future<List<TocEntry>> contents();

  /// The characters of text the book has (an EPUB's, counted as
  /// [fractionAt] counts them); 0 for a book of pages (PDF, comic). Tells
  /// how long a stretch of it takes to read.
  int get textLength;

  /// Whether [search] can find words in it: not in a comic's pictures.
  bool get searchable;

  /// Where [query] is in the book, in its order, at most [searchLimit]
  /// places; upper or lower case and accents make no difference.
  Future<List<SearchHit>> search(String query);

  /// Where a link at [at] on page [index] goes, as a fraction of the book
  /// (see [pageAt]); null when there is no link there. [at] is in the
  /// page's own unit square: (0, 0) top left, (1, 1) bottom right.
  double? linkAt(int index, Offset at);

  Future<void> dispose();
}

/// A book whose pages are what the file says (PDF, comic).
mixin FixedPages implements BookDocument {
  @override
  bool get reflowable => false;

  @override
  bool get rightToLeft => false;

  @override
  bool pageHasOwnShape(int index) => true;

  @override
  bool layout(
    Size size,
    EpubTypography typography, {
    EdgeInsets keepClear = EdgeInsets.zero,
  }) => false;

  @override
  Future<bool> layoutGradually(
    Size size,
    EpubTypography typography, {
    EdgeInsets keepClear = EdgeInsets.zero,
    VoidCallback? beforeChange,
  }) async => false;

  @override
  int get layoutVersion => 0;

  /// Nothing to get ready by default: PDFium draws a page when shown.
  @override
  Future<void> warmPage(int index, BuildContext context) async {}

  @override
  double fractionOf(int index) => pageCount == 0 ? 0 : index / pageCount;

  @override
  int pageAt(double fraction) => pageCount == 0
      ? 0
      : (fraction * pageCount).round().clamp(0, pageCount - 1);

  @override
  Future<List<TocEntry>> contents() async => const [];

  @override
  int get textLength => 0;

  @override
  bool get searchable => false;

  @override
  Future<List<SearchHit>> search(String query) async => const [];

  @override
  double? linkAt(int index, Offset at) => null;

  @override
  bool get selectable => false;

  @override
  int? offsetAt(int index, Offset at, {bool near = false}) => null;

  @override
  TextRange? wordAt(int index, Offset at) => null;

  @override
  List<Rect> rectsOf(int index, TextRange range) => const [];

  @override
  String textOf(TextRange range) => '';

  @override
  double fractionAt(int offset) => 0;

  @override
  Rect? badgeOf(int index, TextRange range) => null;
}

/// The book [source] opened for reading. Throws [NotReadable] for a
/// format the reader does not handle (yet).
///
/// A PDF on disk stays there (PDFium reads what it needs); only its first
/// bytes are read here. A comic or an EPUB is unzipped and parsed in
/// another isolate, so a big one does not freeze the screen; in a browser,
/// which has none, on the page's own thread, a step at a time between
/// frames.
Future<BookDocument> openBook(BookSource source) async {
  final head = switch (source) {
    BookFile(:final path) => await _readHead(File(path)),
    BookBytes(:final bytes) => Uint8List.sublistView(
      bytes,
      0,
      math.min(headLength, bytes.length),
    ),
  };
  switch (headFormat(head)) {
    case HeadFormat.pdf:
      return switch (source) {
        BookFile(:final path) => PdfBookDocument.open(path),
        BookBytes(:final bytes) => PdfBookDocument.openBytes(bytes),
      };
    case HeadFormat.unknown:
      throw const NotReadable('this file type');
    case HeadFormat.zip:
      final zip = await switch (source) {
        BookFile(:final path) => compute(_readZipFile, path),
        // compute() in a browser would run it all at once, right here.
        BookBytes(:final bytes) =>
          kIsWeb ? readZipBookGradually(bytes) : compute(readZipBook, bytes),
      };
      return zipBookDocument(zip);
  }
}

/// The document a zip book reads as: a comic, an EPUB of text, or an EPUB
/// of pictures (a manga made into one), read as a comic. [epubSlice]: how
/// long an EPUB of text is cut at a time, between frames (null: at once).
/// Throws [NotReadable] for a zip that is neither.
BookDocument zipBookDocument(
  ZipBook zip, {
  Duration? epubSlice = const Duration(milliseconds: 8),
}) => switch (zip.format) {
  BookFormat.comic => ComicBookDocument(
    zip.pages,
    rightToLeft: zip.rightToLeft,
  ),
  BookFormat.epub => switch (zip.epub) {
    final EpubBook book when book.isPictureBook => EpubComicDocument(book),
    final EpubBook book => EpubBookDocument(book, slice: epubSlice),
    null => throw const NotReadable('this EPUB file'),
  },
  _ => throw const NotReadable('this file type'),
};

ZipBook _readZipFile(String path) => readZipBook(File(path).readAsBytesSync());

Future<Uint8List> _readHead(File file) async {
  final raf = await file.open();
  try {
    return await raf.read(headLength);
  } finally {
    await raf.close();
  }
}

/// A comic: each page is an image in the zip.
class ComicBookDocument with FixedPages implements BookDocument {
  /// The page images, encoded (PNG, JPEG...), in reading order.
  ComicBookDocument(this._pages, {this.rightToLeft = false});

  final List<Uint8List> _pages;

  @override
  final bool rightToLeft;

  @override
  int get pageCount => _pages.length;

  @override
  double pageAspectRatio(int index) {
    final size = encodedImageSize(_pages[index]);
    return size == null || size.height == 0 ? 2 / 3 : size.width / size.height;
  }

  /// Drawings keep their colours, whatever the theme. A small one grows to
  /// the space it gets, as [pageImage] does.
  @override
  Widget buildPage(
    int index,
    PageColors colors, {
    List<PageMark> marks = const [],
  }) => SizedBox.expand(
    child: Image.memory(
      _pages[index],
      fit: BoxFit.contain,
      gaplessPlayback: true,
    ),
  );

  /// The scan decoded into the image cache, under the key [Image.memory]
  /// looks it up by (these same bytes).
  @override
  Future<void> warmPage(int index, BuildContext context) => precacheImage(
    MemoryImage(_pages[index]),
    context,
    // A scan that cannot be read says so when its page shows.
    onError: (_, _) {},
  );

  @override
  Future<ui.Image> pageImage(
    int index,
    Size maxSize,
    PageColors colors, {
    List<PageMark> marks = const [],
  }) async {
    // The size from the header, then one decode straight at the size
    // needed, not at full scan resolution. Not ImageDescriptor's size: the
    // browser's throws. A header we cannot read: decoded whole, and the
    // sheet scales it down.
    final bytes = _pages[index];
    final natural = encodedImageSize(bytes);
    final fit = natural == null
        ? null
        : _fit(
            Size(natural.width.toDouble(), natural.height.toDouble()),
            maxSize,
          );
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: fit?.width.round(),
      targetHeight: fit?.height.round(),
    );
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  @override
  Future<void> dispose() async {}
}

/// [natural] scaled to fit in [box], aspect kept.
Size _fit(Size natural, Size box) {
  final scale = [
    box.width / natural.width,
    box.height / natural.height,
  ].reduce((a, b) => a < b ? a : b);
  return Size(
    (natural.width * scale).clamp(1, double.infinity),
    (natural.height * scale).clamp(1, double.infinity),
  );
}

/// A PDF, drawn by PDFium (pdfrx).
class PdfBookDocument with FixedPages implements BookDocument {
  PdfBookDocument._(this._document);

  static Future<PdfBookDocument> open(String path) async {
    await pdfrxFlutterInitialize();
    return PdfBookDocument._(await PdfDocument.openFile(path));
  }

  /// From memory (a browser's cache): PDFium takes the whole file.
  static Future<PdfBookDocument> openBytes(Uint8List bytes) async {
    await pdfrxFlutterInitialize();
    return PdfBookDocument._(await PdfDocument.openData(bytes));
  }

  final PdfDocument _document;

  @override
  int get pageCount => _document.pages.length;

  @override
  double pageAspectRatio(int index) {
    final page = _document.pages[index];
    return page.height == 0 ? 2 / 3 : page.width / page.height;
  }

  /// The page is drawn black on white, then recoloured (see
  /// [PageColors.recolor]): in the dark theme a PDF reads light on dark.
  @override
  Widget buildPage(
    int index,
    PageColors colors, {
    List<PageMark> marks = const [],
  }) {
    final page = PdfPageView(
      document: _document,
      pageNumber: index + 1,
      decoration: const BoxDecoration(color: Colors.white),
    );
    final recolor = colors.recolor;
    return recolor == null
        ? page
        : ColorFiltered(colorFilter: recolor, child: page);
  }

  @override
  Future<ui.Image> pageImage(
    int index,
    Size maxSize,
    PageColors colors, {
    List<PageMark> marks = const [],
  }) async {
    final page = _document.pages[index];
    final fit = _fit(Size(page.width, page.height), maxSize);
    final rendered = await page.render(
      fullWidth: fit.width,
      fullHeight: fit.height,
      backgroundColor: 0xFFFFFFFF,
    );
    if (rendered == null) throw StateError('PDFium could not draw page $index');
    final ui.Image image;
    try {
      image = await rendered.createImage();
    } finally {
      rendered.dispose();
    }
    final recolor = colors.recolor;
    if (recolor == null) return image;
    try {
      final recorder = ui.PictureRecorder();
      Canvas(recorder)
          .drawImage(image, Offset.zero, Paint()..colorFilter = recolor);
      final picture = recorder.endRecording();
      try {
        return await picture.toImage(image.width, image.height);
      } finally {
        picture.dispose();
      }
    } finally {
      image.dispose();
    }
  }

  /// The PDF's outline (bookmarks), when it has one.
  @override
  Future<List<TocEntry>> contents() async {
    final entries = <TocEntry>[];
    void walk(List<PdfOutlineNode> nodes, int depth) {
      for (final node in nodes) {
        final page = node.dest?.pageNumber;
        final title = node.title.trim();
        if (page != null && title.isNotEmpty) {
          entries.add(TocEntry(title, fractionOf(page - 1), depth: depth));
        }
        walk(node.children, depth + 1);
      }
    }

    walk(await _document.loadOutline(), 0);
    return entries;
  }

  @override
  bool get searchable => true;

  /// Each page's text, folded for search, read once (PDFium reads a page
  /// at a time).
  final _pageTexts = <int, Future<(String, String)>>{};

  Future<(String, String)> _pageText(int index) =>
      _pageTexts[index] ??= () async {
        final page = await _document.pages[index].ensureLoaded();
        final text = (await page.loadText())?.fullText ?? '';
        return (text, foldForSearch(text));
      }();

  @override
  Future<List<SearchHit>> search(String query) async {
    final folded = searchQuery(query);
    final hits = <SearchHit>[];
    if (folded.isEmpty) return hits;
    for (var page = 0; page < pageCount && hits.length < searchLimit; page++) {
      final (text, foldedText) = await _pageText(page);
      for (final at in matchesIn(
        foldedText,
        folded,
        limit: searchLimit - hits.length,
      )) {
        final cut = snippet(text, at, at + folded.length);
        hits.add(
          SearchHit(
            fraction: fractionOf(page),
            before: cut.before,
            match: cut.match,
            after: cut.after,
          ),
        );
      }
    }
    return hits;
  }

  @override
  Future<void> dispose() => _document.dispose();
}
