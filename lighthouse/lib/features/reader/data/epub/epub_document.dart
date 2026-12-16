import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import '../../../../core/log.dart';
import '../book_document.dart';
import '../image_size.dart';
import '../search.dart';
import 'epub_book.dart';
import 'epub_layout.dart';

/// An EPUB in the reader: reflowable, so it has pages only once laid out
/// for a size ([layout]); the reader screen does that for the sheet it
/// shows, and again when the window changes.
class EpubBookDocument implements BookDocument {
  /// [slice]: how long [layoutGradually] cuts pages before it lets a frame
  /// through; null cuts the whole book at once (the widget tests' fake
  /// clock would otherwise need a pump per slice).
  EpubBookDocument(this.book, {this.slice = const Duration(milliseconds: 8)});

  final EpubBook book;
  final Duration? slice;

  /// The type of the current layout.
  EpubTypography get typography =>
      _layout?.typography ?? const EpubTypography();

  /// The blank border of the current layout's pages.
  EdgeInsets get margins => _layout?.margins ?? EdgeInsets.zero;

  EpubLayout? _layout;

  /// The layout before the current one, kept until the next change: a
  /// frame may still paint its pages while the screen catches up.
  EpubLayout? _retired;
  int _version = 0;

  /// Decoded images by path, the most recently used last. Users get
  /// clones (see [ui.Image.clone]), so one can be dropped from here while
  /// a page still shows it.
  final _decoded = <String, ui.Image>{};
  final _decoding = <String, Future<ui.Image?>>{};

  /// Enough for the pages the reader keeps ready around the one shown: with
  /// two side by side, four spreads of two. At 8, a spread being decoded
  /// ahead pushed out the one a turn was landing on: decoded again, it
  /// showed blank paper for a frame or two (a manga's pages flashed white).
  static const _keepDecoded = 12;

  /// Images are decoded at most this wide: enough for any page.
  static const _maxImageWidth = 2048;

  bool _disposed = false;

  EpubLayout get _current {
    final layout = _layout;
    if (layout == null) throw StateError('EPUB not laid out yet');
    return layout;
  }

  @override
  bool get reflowable => true;

  /// Its text is laid out left to right, whatever its spine says: pages
  /// turning the other way would go against the lines.
  @override
  bool get rightToLeft => false;

  @override
  int get pageCount => _layout?.pages.length ?? 0;

  @override
  int get layoutVersion => _version;

  /// The layout being cut by [layoutGradually], not shown yet.
  EpubLayout? _cutting;

  /// Whether [layout] would change nothing: the pages, or those being cut,
  /// are already for this.
  bool _laidOutFor(Size size, EpubTypography typography, EdgeInsets clear) {
    final target = _cutting ?? _layout;
    return size.isEmpty ||
        (target?.size == size &&
            target?.typography == typography &&
            target?.keepClear == clear);
  }

  @override
  bool layout(
    Size size,
    EpubTypography typography, {
    EdgeInsets keepClear = EdgeInsets.zero,
  }) {
    if (_laidOutFor(size, typography, keepClear) && _cutting == null) {
      return false;
    }
    _stopCutting();
    _show(EpubLayout(book, size, typography: typography, keepClear: keepClear));
    return true;
  }

  @override
  Future<bool> layoutGradually(
    Size size,
    EpubTypography typography, {
    EdgeInsets keepClear = EdgeInsets.zero,
    VoidCallback? beforeChange,
  }) async {
    if (_laidOutFor(size, typography, keepClear)) return false;
    _stopCutting();
    final next = _cutting = EpubLayout.uncut(
      book,
      size,
      typography: typography,
      keepClear: keepClear,
    );
    // The first slice right away: a short book is ready in this call.
    while (!next.paginate(budget: slice)) {
      await Future<void>.delayed(Duration.zero);
      // Closed, or cut for another size since.
      if (_cutting != next) return false;
    }
    _cutting = null;
    beforeChange?.call();
    _show(next);
    return true;
  }

  void _stopCutting() {
    _cutting?.dispose();
    _cutting = null;
  }

  void _show(EpubLayout layout) {
    _retired?.dispose();
    _retired = _layout;
    _layout = layout;
    _version++;
  }

  @override
  double pageAspectRatio(int index) {
    final layout = _layout;
    if (layout == null || index >= layout.pages.length) return 2 / 3;
    final picture = layout.pages[index].picture;
    return picture == null || picture.isEmpty
        ? layout.size.aspectRatio
        : picture.aspectRatio;
  }

  /// A picture of a page; a page of text has the sheet's shape.
  @override
  bool pageHasOwnShape(int index) {
    final layout = _layout;
    return layout != null &&
        index < layout.pages.length &&
        layout.pages[index].picture != null;
  }

  @override
  double fractionOf(int index) => _layout?.fractionOf(index) ?? 0;

  @override
  int pageAt(double fraction) => _layout?.pageAt(fraction) ?? 0;

  @override
  Future<List<TocEntry>> contents() async {
    final length = book.length;
    if (length == 0) return const [];
    final entries = [
      for (final entry in book.toc)
        if (book.offsetOf(entry.target) case final offset?)
          TocEntry(entry.title, offset / length, depth: entry.depth),
    ];
    if (entries.isNotEmpty) return entries;
    // No table of contents: each chapter that opens with a heading.
    var start = 0;
    for (final chapter in book.chapters) {
      if (chapter.blocks.firstOrNull case final TextBlock heading
          when heading.kind == TextKind.heading) {
        entries.add(TocEntry(heading.text, start / length));
      }
      start += chapter.length;
    }
    return entries;
  }

  @override
  double? linkAt(int index, Offset at) {
    final layout = _layout;
    if (layout == null || index < 0 || index >= layout.pages.length) {
      return null;
    }
    final href = layout.linkAt(
      index,
      Offset(at.dx * layout.size.width, at.dy * layout.size.height),
    );
    final offset = href == null ? null : book.offsetOf(href);
    if (offset == null || book.length == 0) return null;
    return offset / book.length;
  }

  @override
  bool get selectable => true;

  /// [at] in the unit square, at the current layout's size.
  Offset? _point(int index, Offset at) {
    final layout = _layout;
    if (layout == null || index < 0 || index >= layout.pages.length) {
      return null;
    }
    return Offset(at.dx * layout.size.width, at.dy * layout.size.height);
  }

  @override
  int? offsetAt(int index, Offset at, {bool near = false}) {
    final point = _point(index, at);
    return point == null ? null : _layout!.offsetAt(index, point, near: near);
  }

  @override
  TextRange? wordAt(int index, Offset at) {
    final point = _point(index, at);
    return point == null ? null : _layout!.wordAt(index, point);
  }

  @override
  List<Rect> rectsOf(int index, TextRange range) {
    final layout = _layout;
    if (layout == null) return const [];
    final size = layout.size;
    return [
      for (final r in layout.rectsOf(index, range.start, range.end))
        Rect.fromLTRB(
          r.left / size.width,
          r.top / size.height,
          r.right / size.width,
          r.bottom / size.height,
        ),
    ];
  }

  @override
  Rect? badgeOf(int index, TextRange range) {
    final layout = _layout;
    if (layout == null) return null;
    final r = layout.badgeOf(index, range.start, range.end);
    if (r == null) return null;
    final size = layout.size;
    return Rect.fromLTRB(
      r.left / size.width,
      r.top / size.height,
      r.right / size.width,
      r.bottom / size.height,
    );
  }

  @override
  double fractionAt(int offset) =>
      book.length == 0 ? 0 : (offset / book.length).clamp(0.0, 1.0);

  @override
  int get textLength => book.length;

  @override
  bool get searchable => true;

  /// Each paragraph's text, where it starts in the book, and the same
  /// folded for search; gathered on the first search.
  late final List<(int, String, String)> _searchable = () {
    final blocks = <(int, String, String)>[];
    var start = 0;
    for (final chapter in book.chapters) {
      for (final block in chapter.blocks) {
        if (block is TextBlock) {
          blocks.add((start, block.text, foldForSearch(block.text)));
        }
        start += block.length;
      }
    }
    return blocks;
  }();

  @override
  Future<List<SearchHit>> search(String query) async {
    final folded = searchQuery(query);
    final hits = <SearchHit>[];
    if (folded.isEmpty) return hits;
    for (final (start, text, foldedText) in _searchable) {
      for (final at in matchesIn(
        foldedText,
        folded,
        limit: searchLimit - hits.length,
      )) {
        final cut = snippet(text, at, at + folded.length);
        hits.add(
          SearchHit(
            fraction: fractionAt(start + at),
            before: cut.before,
            match: cut.match,
            after: cut.after,
            range: TextRange(
              start: start + at,
              end: start + at + folded.length,
            ),
          ),
        );
      }
      if (hits.length >= searchLimit) break;
    }
    return hits;
  }

  @override
  String textOf(TextRange range) {
    final parts = <String>[];
    var start = 0;
    for (final chapter in book.chapters) {
      if (start >= range.end) break;
      if (start + chapter.length <= range.start) {
        start += chapter.length;
        continue;
      }
      for (final block in chapter.blocks) {
        final end = start + block.length;
        if (block is TextBlock && end > range.start && start < range.end) {
          parts.add(
            block.text.substring(
              math.max(0, range.start - start),
              math.min(block.length, range.end - start),
            ),
          );
        }
        start = end;
      }
    }
    return parts.join('\n').trim();
  }

  @override
  Widget buildPage(
    int index,
    PageColors colors, {
    List<PageMark> marks = const [],
  }) => _EpubPageView(
    key: ValueKey((_version, index)),
    document: this,
    layout: _current,
    index: index,
    ink: colors.ink,
    marks: marks,
  );

  @override
  Future<ui.Image> pageImage(
    int index,
    Size maxSize,
    PageColors colors, {
    List<PageMark> marks = const [],
  }) async {
    final layout = _current;
    final images = await _imagesFor(layout.pages[index]);
    try {
      final own = layout.pages[index].picture;
      // A picture of a page shown in its own shape: that shape, as large as
      // fits. Anything else: the sheet laid out, scaled.
      final size = own != null && !_sameShape(maxSize, layout.size)
          ? applyBoxFit(BoxFit.contain, own, maxSize).destination
          : layout.size *
                math.min(
                  maxSize.width / layout.size.width,
                  maxSize.height / layout.size.height,
                );
      final recorder = ui.PictureRecorder();
      _paintPage(
        Canvas(recorder),
        layout,
        index,
        size,
        images,
        ink: colors.ink,
        marks: marks,
      );
      final picture = recorder.endRecording();
      try {
        return await picture.toImage(
          math.max(1, size.width.round()),
          math.max(1, size.height.round()),
        );
      } finally {
        picture.dispose();
      }
    } finally {
      for (final image in images.values) {
        image.dispose();
      }
    }
  }

  /// Whether [a] and [b] have the same shape, near enough: a sheet shown
  /// as laid out (a hair off while a window changes).
  static bool _sameShape(Size a, Size b) =>
      (a.aspectRatio - b.aspectRatio).abs() < 0.02;

  /// Draws page [index] of [layout] over [size]: a picture of a page shown
  /// in a shape other than the sheet's (its own) fills it, as large as
  /// fits, in the middle; anything else is the sheet laid out, scaled to
  /// fit.
  static void _paintPage(
    Canvas canvas,
    EpubLayout layout,
    int index,
    Size size,
    Map<String, ui.Image> images, {
    required Color ink,
    List<PageMark> marks = const [],
  }) {
    final page = layout.pages[index];
    final own = page.picture;
    if (own != null && !_sameShape(size, layout.size)) {
      final image = images[page.images.first.path];
      if (image == null) return;
      final shown = applyBoxFit(BoxFit.contain, own, size).destination;
      canvas.drawImageRect(
        image,
        Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
        Alignment.center.inscribe(shown, Offset.zero & size),
        Paint()..filterQuality = FilterQuality.medium,
      );
      return;
    }
    final scale = math.min(
      size.width / layout.size.width,
      size.height / layout.size.height,
    );
    canvas
      ..save()
      ..scale(scale);
    layout.paint(canvas, index, images, ink: ink, marks: marks);
    canvas.restore();
  }

  /// The page's images decoded into the cache, for its live page to find.
  @override
  Future<void> warmPage(int index, BuildContext context) async {
    final layout = _layout;
    if (layout == null || index >= layout.pages.length) return;
    for (final image in (await _imagesFor(layout.pages[index])).values) {
      image.dispose();
    }
  }

  /// The images [page] shows as clones the caller disposes, when all of
  /// them are decoded already; null when one is not.
  Map<String, ui.Image>? _decodedFor(EpubPage page) {
    final paths = {for (final piece in page.images) piece.path};
    if (!paths.every(_decoded.containsKey)) return null;
    return {
      for (final path in paths)
        // Moved to the end: the most recently used.
        path: (_decoded[path] = _decoded.remove(path)!).clone(),
    };
  }

  /// The images [page] shows, decoded, as clones the caller disposes.
  Future<Map<String, ui.Image>> _imagesFor(EpubPage page) async {
    final result = <String, ui.Image>{};
    for (final piece in page.images) {
      final image = await _image(piece.path);
      if (image != null) result[piece.path] = image;
    }
    return result;
  }

  Future<ui.Image?> _image(String path) async {
    var image = _decoded.remove(path);
    if (image == null) {
      // Two pages asking at once share one decode.
      final pending = _decoding.putIfAbsent(path, () => _decode(path));
      image = await pending;
      unawaited(_decoding.remove(path)); // Done: awaited just above.
      if (image == null || _disposed) return null;
      // The other asker got here first and cached this same image.
      final cached = _decoded.remove(path);
      if (cached != null && !identical(cached, image)) {
        image.dispose();
        image = cached;
      }
    }
    _decoded[path] = image; // Most recently used: last.
    while (_decoded.length > _keepDecoded) {
      _decoded.remove(_decoded.keys.first)?.dispose();
    }
    return image.clone();
  }

  Future<ui.Image?> _decode(String path) async {
    final bytes = book.images[path];
    if (bytes == null) return null;
    try {
      // The width from the file's header, not an ImageDescriptor's: in a
      // browser an encoded descriptor's width throws, and every image was
      // left blank.
      final width = encodedImageSize(bytes)?.width ?? 0;
      final codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: width > _maxImageWidth ? _maxImageWidth : null,
      );
      try {
        return (await codec.getNextFrame()).image;
      } finally {
        codec.dispose();
      }
    } on Object catch (e) {
      // An image the engine cannot read: left blank.
      log.warning('reader', 'image $path not decoded', e);
      return null;
    }
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    _stopCutting();
    _layout?.dispose();
    _retired?.dispose();
    _layout = _retired = null;
    for (final image in _decoded.values) {
      image.dispose();
    }
    _decoded.clear();
  }
}

/// Page [index] of [layout], drawn to fill the space it gets; its images
/// appear once decoded.
class _EpubPageView extends StatefulWidget {
  const _EpubPageView({
    super.key,
    required this.document,
    required this.layout,
    required this.index,
    required this.ink,
    this.marks = const [],
  });

  final EpubBookDocument document;
  final EpubLayout layout;
  final int index;
  final Color ink;
  final List<PageMark> marks;

  @override
  State<_EpubPageView> createState() => _EpubPageViewState();
}

class _EpubPageViewState extends State<_EpubPageView> {
  Map<String, ui.Image> _images = const {};

  @override
  void initState() {
    super.initState();
    final page = widget.layout.pages[widget.index];
    if (page.images.isEmpty) return;
    // Decoded already (the turn's pictures, a warmed page): drawn from the
    // first frame. Fetched, they came a frame later: a blank page flashed.
    final ready = widget.document._decodedFor(page);
    if (ready != null) {
      _images = ready;
      return;
    }
    unawaited(
      widget.document._imagesFor(page).then((images) {
        if (!mounted) {
          for (final image in images.values) {
            image.dispose();
          }
          return;
        }
        setState(() => _images = images);
      }),
    );
  }

  @override
  void dispose() {
    for (final image in _images.values) {
      image.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.expand(
    child: CustomPaint(
      painter: _PagePainter(
        widget.layout,
        widget.index,
        _images,
        widget.ink,
        widget.marks,
      ),
    ),
  );
}

class _PagePainter extends CustomPainter {
  _PagePainter(this.layout, this.index, this.images, this.ink, this.marks);

  final EpubLayout layout;
  final int index;
  final Map<String, ui.Image> images;
  final Color ink;
  final List<PageMark> marks;

  // The sheet can differ by a hair from the size laid out for (while the
  // window changes), or be a picture of a page's own shape.
  @override
  void paint(Canvas canvas, Size size) => EpubBookDocument._paintPage(
    canvas,
    layout,
    index,
    size,
    images,
    ink: ink,
    marks: marks,
  );

  @override
  bool shouldRepaint(_PagePainter old) =>
      old.layout != layout ||
      old.index != index ||
      old.images != images ||
      old.ink != ink ||
      !listEquals(old.marks, marks);
}
