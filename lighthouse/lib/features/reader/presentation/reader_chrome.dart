import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/input_kind.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/l10n.dart';
import '../../../widgets/focus_ring.dart';
import '../application/chapters.dart';
import '../application/reader_controller.dart';
import '../data/bookmark.dart';
import 'reader_screen.dart';

/// Draws page [page] about [size] (logical pixels): the ruler's preview.
typedef PageThumbnail = Future<ui.Image> Function(int page, Size size);

/// The controls over the book, as floating islands over the desk: the
/// title (back, the book, the chapter) at the top left, the tools at the
/// top right, and the chapter ruler at the bottom. On touch, or in a
/// narrow window, the top two are one island across the width.
class ReaderChrome extends StatelessWidget {
  const ReaderChrome({
    super.key,
    required this.session,
    required this.chapters,
    this.shown,
    required this.onBack,
    required this.onSeek,
    required this.onPrevious,
    required this.onNext,
    required this.onContents,
    required this.onBookmark,
    required this.onDisplay,
    this.onSearch,
    required this.fullScreen,
    required this.onFullScreen,
    this.zoomed = false,
    this.onZoom,
    this.onShortcuts,
    this.hints = false,
    this.matches = const [],
    this.thumbnail,
    this.onBusy,
    this.rulerFocus,
    this.rightToLeft = false,
  });

  final ReaderSession session;

  /// The book is read from right to left (a manga): the ruler starts on the
  /// right, and the button on the left goes to the next page.
  final bool rightToLeft;

  /// The book cut at its contents' top level (see [chaptersOf]).
  final List<Chapter> chapters;

  /// The first and last pages shown, when two are side by side.
  final (int, int)? shown;
  final VoidCallback onBack;
  final ValueChanged<int> onSeek;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onContents;
  final VoidCallback onBookmark;
  final VoidCallback onDisplay;

  /// Null for a book without words to search (a comic).
  final VoidCallback? onSearch;
  final bool fullScreen;

  /// Null: no button (a TV, always full screen).
  final VoidCallback? onFullScreen;

  /// The page is zoomed in: the zoom button lets go of it.
  final bool zoomed;

  /// Null: no zoom button (an EPUB, whose type has its own size).
  final VoidCallback? onZoom;

  /// Shows the keys of the controls; null on touch (no keys to show).
  final VoidCallback? onShortcuts;

  /// The chapter ruler's, for the reader to give it the focus.
  final FocusNode? rulerFocus;

  /// Whether each control shows its key under it (`?` held).
  final bool hints;

  /// Where the search's matches are (fractions of the book): ticks on the
  /// ruler.
  final List<double> matches;
  final PageThumbnail? thumbnail;

  /// Told true while the pointer is over an island or drags the ruler, and
  /// false after: the islands do not fade out under it.
  final ValueChanged<bool>? onBusy;

  int get _last => shown?.$2 ?? session.page;

  /// How far the reader has got: the end of the last page shown.
  double get read {
    final count = session.pageCount;
    if (count == 0 || _last + 1 >= count) return 1;
    return session.document.fractionOf(_last + 1);
  }

  @override
  Widget build(BuildContext context) {
    final compact =
        isTouch(context) || MediaQuery.sizeOf(context).width < _wideEnough;
    final fraction = session.pageCount == 0
        ? 0.0
        : session.document.fractionOf(session.page);
    final current = chapterAt(chapters, fraction);
    final title = _TitleIsland(
      session: session,
      chapter: chapters[current].title,
      onBack: onBack,
      hints: hints,
    );
    final tools = _Tools(
      session: session,
      onSearch: onSearch,
      onContents: onContents,
      onBookmark: onBookmark,
      onDisplay: onDisplay,
      fullScreen: fullScreen,
      onFullScreen: onFullScreen,
      zoomed: zoomed,
      onZoom: onZoom,
      onShortcuts: onShortcuts,
      hints: hints,
    );
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(_gap),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: compact
                  ? _busy(
                      ReaderIsland(
                        child: Row(
                          children: [
                            Expanded(child: title),
                            tools,
                          ],
                        ),
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Flexible(child: _busy(ReaderIsland(child: title))),
                        const SizedBox(width: 48),
                        _busy(ReaderIsland(child: tools)),
                      ],
                    ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: compact ? double.infinity : _rulerWidth,
                  ),
                  child: _busy(
                    ReaderIsland(
                      padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
                      child: _RulerIsland(
                        session: session,
                        chapters: chapters,
                        current: current,
                        shown: shown,
                        read: read,
                        onSeek: onSeek,
                        onPrevious: onPrevious,
                        onNext: onNext,
                        matches: matches,
                        thumbnail: thumbnail,
                        onBusy: onBusy,
                        hints: hints,
                        focusNode: rulerFocus,
                        rightToLeft: rightToLeft,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _busy(Widget island) => onBusy == null
      ? island
      : MouseRegion(
          onEnter: (_) => onBusy!(true),
          onExit: (_) => onBusy!(false),
          child: island,
        );

  /// Below this width the top islands become one bar.
  static const _wideEnough = 640.0;

  /// The widest the ruler gets: past it a chapter is hard to aim at.
  static const _rulerWidth = 760.0;

  /// Between the islands and the window's edges.
  static const _gap = 12.0;
}

/// A rounded, dark island of controls, whatever the reading theme: like
/// the video player's, it must read over any page.
class ReaderIsland extends StatelessWidget {
  const ReaderIsland({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(4),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.osdSurface,
        borderRadius: BorderRadius.circular(tokens.radiusLg),
        boxShadow: tokens.shadowMenu,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: IconTheme.merge(
          data: IconThemeData(color: tokens.osdInk),
          child: DefaultTextStyle.merge(
            style: TextStyle(color: tokens.osdInk),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// A key, as printed on it: what the shortcut hints and the search's
/// footer show.
class KeyCap extends StatelessWidget {
  const KeyCap(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      constraints: const BoxConstraints(minWidth: 22),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: tokens.osdAccent,
        borderRadius: BorderRadius.circular(tokens.radiusSm),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: tokens.osdAccentInk, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// [child] with [keys] under it (or [above] it) while [shown]: one hint of
/// the shortcut layer. Drawn outside [child]'s box, so nothing moves.
class _Hinted extends StatelessWidget {
  const _Hinted({
    required this.shown,
    required this.keys,
    required this.child,
    this.above = false,
  });

  final bool shown;
  final String keys;
  final Widget child;
  final bool above;

  @override
  Widget build(BuildContext context) {
    if (!shown) return child;
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        child,
        Positioned(
          top: above ? -26 : null,
          bottom: above ? null : -26,
          child: IgnorePointer(child: KeyCap(keys)),
        ),
      ],
    );
  }
}

/// Back, the book's title and, under it, the chapter the reader is in.
class _TitleIsland extends StatelessWidget {
  const _TitleIsland({
    required this.session,
    required this.chapter,
    required this.onBack,
    required this.hints,
  });

  final ReaderSession session;
  final String? chapter;
  final VoidCallback onBack;
  final bool hints;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Hinted(
          shown: hints,
          keys: context.l10n.keyEsc,
          // A remote's own Back stands for it: the arrows pass it by.
          child: ExcludeFocus(
            excluding: inputKind(context) == InputKind.remote,
            child: IconButton(
              key: ReaderScreen.backButton,
              color: tokens.osdInk,
              tooltip: context.l10n.back,
              icon: const Icon(Icons.arrow_back),
              onPressed: onBack,
            ),
          ),
        ),
        Flexible(
          child: Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleSmall?.copyWith(color: tokens.osdInk),
                ),
                if (chapter case final chapter?)
                  Text(
                    chapter,
                    key: ReaderScreen.chapterText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(color: tokens.osdInkMuted),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Search, contents, bookmark, display, full screen and the keys.
class _Tools extends StatelessWidget {
  const _Tools({
    required this.session,
    required this.onSearch,
    required this.onContents,
    required this.onBookmark,
    required this.onDisplay,
    required this.fullScreen,
    required this.onFullScreen,
    this.zoomed = false,
    this.onZoom,
    required this.onShortcuts,
    required this.hints,
  });

  final ReaderSession session;
  final VoidCallback? onSearch;
  final VoidCallback onContents;
  final VoidCallback onBookmark;
  final VoidCallback onDisplay;
  final bool fullScreen;
  final VoidCallback? onFullScreen;
  final bool zoomed;
  final VoidCallback? onZoom;
  final VoidCallback? onShortcuts;
  final bool hints;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = context.l10n;
    Widget button({
      required Key key,
      required String keys,
      required String tooltip,
      required IconData icon,
      required VoidCallback onPressed,
      bool selected = false,
      IconData? selectedIcon,
    }) => _Hinted(
      shown: hints,
      keys: keys,
      child: IconButton(
        key: key,
        color: tokens.osdInk,
        tooltip: tooltip,
        isSelected: selected,
        icon: Icon(icon),
        selectedIcon: selectedIcon == null
            ? null
            : Icon(selectedIcon, color: tokens.accent2),
        onPressed: onPressed,
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (onSearch case final onSearch?)
          button(
            key: ReaderScreen.searchButton,
            // Ctrl+F too, but a hint is as narrow as its button.
            keys: '/',
            tooltip: l10n.searchInBook,
            icon: Icons.search,
            onPressed: onSearch,
          ),
        button(
          key: ReaderScreen.contentsButton,
          keys: 'T',
          tooltip: l10n.contentsAndBookmarks,
          icon: Icons.toc,
          onPressed: onContents,
        ),
        button(
          key: ReaderScreen.bookmarkButton,
          keys: 'B',
          tooltip: session.bookmarked ? l10n.removeBookmark : l10n.bookmarkPage,
          icon: Icons.bookmark_border,
          selected: session.bookmarked,
          selectedIcon: Icons.bookmark,
          onPressed: onBookmark,
        ),
        button(
          key: ReaderScreen.displayButton,
          keys: 'A',
          tooltip: l10n.display,
          icon: Icons.text_format,
          onPressed: onDisplay,
        ),
        if (onZoom case final onZoom?)
          button(
            key: ReaderScreen.zoomButton,
            keys: zoomed ? '0' : '+',
            tooltip: zoomed ? l10n.zoomOut : l10n.zoomIn,
            icon: zoomed ? Icons.zoom_out : Icons.zoom_in,
            onPressed: onZoom,
          ),
        if (onFullScreen case final onFullScreen?)
          button(
            key: ReaderScreen.fullScreenButton,
            keys: 'F',
            tooltip: fullScreen ? l10n.exitFullScreen : l10n.fullScreen,
            icon: fullScreen ? Icons.fullscreen_exit : Icons.fullscreen,
            onPressed: onFullScreen,
          ),
        if (onShortcuts case final onShortcuts?) ...[
          Container(
            width: 1,
            height: 24,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            color: tokens.osdTrack,
          ),
          button(
            key: ReaderScreen.shortcutsButton,
            keys: '?',
            tooltip: l10n.showShortcuts,
            icon: Icons.keyboard_outlined,
            selected: hints,
            selectedIcon: Icons.keyboard,
            onPressed: onShortcuts,
          ),
        ],
      ],
    );
  }
}

/// ‹ and › around the chapter ruler; under it, the chapter and the time
/// (or the pages) left in it, and the page and how much is read.
class _RulerIsland extends StatelessWidget {
  const _RulerIsland({
    required this.session,
    required this.chapters,
    required this.current,
    required this.shown,
    required this.read,
    required this.onSeek,
    required this.onPrevious,
    required this.onNext,
    required this.matches,
    required this.thumbnail,
    required this.onBusy,
    required this.hints,
    this.focusNode,
    this.rightToLeft = false,
  });

  final ReaderSession session;
  final List<Chapter> chapters;
  final int current;
  final (int, int)? shown;
  final bool rightToLeft;
  final double read;
  final ValueChanged<int> onSeek;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final List<double> matches;
  final PageThumbnail? thumbnail;
  final ValueChanged<bool>? onBusy;
  final bool hints;
  final FocusNode? focusNode;

  /// The chapter's title, and what is left of it: minutes for a book of
  /// text, pages for one of pictures; nothing for a book of pictures
  /// without chapters.
  String _whereText(BuildContext context) {
    final l10n = context.l10n;
    final chapter = chapters[current];
    final document = session.document;
    final last = shown?.$2 ?? session.page;
    final String? left;
    if (document.textLength > 0) {
      final chars = (chapter.end - read) * document.textLength;
      left = l10n.chapterMinutesLeft(minutesToRead(chars.round()));
    } else if (chapters.length > 1) {
      final end = chapter.end >= 1
          ? session.pageCount
          : document.pageAt(chapter.end);
      left = l10n.chapterPagesLeft(math.max(0, end - last - 1));
    } else {
      left = null;
    }
    return [?chapter.title, ?left].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = context.l10n;
    final count = session.pageCount;
    final small = Theme.of(context).textTheme.bodySmall;
    final muted = small?.copyWith(color: tokens.osdInkMuted);
    // A remote turns pages on the page itself, and the ruler takes its
    // arrows: these are a mouse's and a finger's.
    final pageButtons = inputKind(context) != InputKind.remote;
    // Each points the way it goes: in a book read from right to left, the
    // one on the left goes to the next page.
    Widget pageButton({required bool next, required bool onLeft}) => _Hinted(
      shown: hints,
      above: true,
      keys: onLeft ? '←' : '→',
      child: ExcludeFocus(
        excluding: !pageButtons,
        child: IconButton(
          key: next ? ReaderScreen.nextButton : ReaderScreen.previousButton,
          color: tokens.osdInk,
          tooltip: next ? l10n.nextPage : l10n.previousPage,
          icon: Icon(onLeft ? Icons.chevron_left : Icons.chevron_right),
          onPressed: next
              ? (session.page < count - 1 ? onNext : null)
              : (session.page > 0 ? onPrevious : null),
        ),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            pageButton(next: rightToLeft, onLeft: true),
            Expanded(
              child: count > 1
                  ? _Hinted(
                      shown: hints,
                      above: true,
                      keys: 'G',
                      child: _Ruler(
                        session: session,
                        chapters: chapters,
                        current: current,
                        read: read,
                        matches: matches,
                        onSeek: onSeek,
                        thumbnail: thumbnail,
                        onBusy: onBusy,
                        focusNode: focusNode,
                        rightToLeft: rightToLeft,
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            pageButton(next: !rightToLeft, onLeft: false),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _whereText(context),
                  key: ReaderScreen.chapterLeftText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: muted,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                switch (shown) {
                  (final first, final last) when first != last => l10n.pagesOf(
                    first + 1,
                    last + 1,
                    count,
                  ),
                  _ => l10n.pageOf(session.page + 1, count),
                },
                key: ReaderScreen.pageText,
                style: small?.copyWith(color: tokens.osdInk),
              ),
              Text(' · ', style: muted),
              Text(
                l10n.percentRead((read * 100).round()),
                key: ReaderScreen.percentText,
                style: muted,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The book as a line of chapters, each as wide as it is long: read ones
/// filled, the current one up to the page, thicker. A tap goes to a page;
/// a drag or the mouse over it shows the page there first. Focused (a
/// remote's way to go far), ← → go to the chapter before or after; in a
/// book without chapters, a tenth of it.
class _Ruler extends StatefulWidget {
  const _Ruler({
    required this.session,
    required this.chapters,
    required this.current,
    required this.read,
    required this.matches,
    required this.onSeek,
    required this.thumbnail,
    required this.onBusy,
    this.focusNode,
    this.rightToLeft = false,
  });

  final FocusNode? focusNode;

  /// The book starts at the ruler's right end.
  final bool rightToLeft;

  final ReaderSession session;
  final List<Chapter> chapters;
  final int current;
  final double read;
  final List<double> matches;
  final ValueChanged<int> onSeek;
  final PageThumbnail? thumbnail;
  final ValueChanged<bool>? onBusy;

  @override
  State<_Ruler> createState() => _RulerState();
}

class _RulerState extends State<_Ruler> {
  /// Where the preview is, from 0 to 1, while the mouse is over the ruler
  /// or a drag is on it.
  double? _at;
  bool _dragging = false;

  /// The thumbnails drawn so far, by page: going back and forth over the
  /// ruler draws each once.
  final _thumbs = <int, ui.Image>{};
  int? _asked;
  Timer? _wait;

  /// The pointer rests this long on a page before it is drawn: a fast
  /// sweep over a long book draws nothing on the way.
  static const _thumbDelay = Duration(milliseconds: 60);
  static const _thumbWidth = 96.0;
  static const _maxThumbs = 24;

  static const _height = 28.0;

  @override
  void dispose() {
    _wait?.cancel();
    for (final image in _thumbs.values) {
      image.dispose();
    }
    super.dispose();
  }

  @override
  void didUpdateWidget(_Ruler old) {
    super.didUpdateWidget(old);
    // New pages (an EPUB laid out again): the pictures are of old ones.
    if (old.session.document.layoutVersion !=
        widget.session.document.layoutVersion) {
      for (final image in _thumbs.values) {
        image.dispose();
      }
      _thumbs.clear();
    }
  }

  int get _count => widget.session.pageCount;

  /// The page at [x] along the ruler (0 to 1).
  int _pageAt(double x) {
    final document = widget.session.document;
    // A book of pages: each page an equal stretch of the ruler.
    if (!document.reflowable) return (x * _count).floor().clamp(0, _count - 1);
    return document.pageAt(x.clamp(0.0, 1.0));
  }

  Size _thumbSize(int page) {
    final aspect = widget.session.document
        .pageAspectRatio(page)
        .clamp(0.4, 1.6);
    return Size(_thumbWidth, _thumbWidth / aspect);
  }

  /// How far into the book [dx] (from the ruler's left end) is, 0 to 1.
  double _along(double dx, double width) {
    final x = (dx / width).clamp(0.0, 1.0);
    return widget.rightToLeft ? 1 - x : x;
  }

  void _point(double dx, double width) {
    if (width <= 0) return;
    final at = _along(dx, width);
    setState(() => _at = at);
    final page = _pageAt(at);
    final thumbnail = widget.thumbnail;
    if (thumbnail == null || _thumbs.containsKey(page) || page == _asked) {
      return;
    }
    _wait?.cancel();
    _wait = Timer(_thumbDelay, () {
      _asked = page;
      unawaited(
        thumbnail(page, _thumbSize(page)).then((image) {
          if (!mounted) return image.dispose();
          if (_thumbs.length >= _maxThumbs) {
            _thumbs.remove(_thumbs.keys.first)?.dispose();
          }
          setState(() => _thumbs[page] = image);
        }, onError: (Object _) {}),
      );
    });
  }

  void _leave() {
    _wait?.cancel();
    setState(() => _at = null);
  }

  /// The page chapter-wise [by] (-1 or 1) from the one shown: the start
  /// of the chapter after, or of this one (of the one before, at its
  /// start).
  int _step(int by) {
    final document = widget.session.document;
    final page = widget.session.page;
    final last = _count - 1;
    if (widget.chapters.length <= 1) {
      final jump = math.max(1, (_count / 10).round());
      return (page + by * jump).clamp(0, last).toInt();
    }
    final starts = {
      for (final c in widget.chapters)
        c.start >= 1 ? last : document.pageAt(c.start).clamp(0, last).toInt(),
    }.toList()..sort();
    return by > 0
        ? starts.firstWhere((s) => s > page, orElse: () => last)
        : starts.lastWhere((s) => s < page, orElse: () => 0);
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent || _count <= 1) return KeyEventResult.ignored;
    // The way the arrow points along the ruler.
    final forward = widget.rightToLeft ? -1 : 1;
    final by = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowLeft => -forward,
      LogicalKeyboardKey.arrowRight => forward,
      _ => null,
    };
    if (by == null) return KeyEventResult.ignored;
    widget.onSeek(_step(by));
    return KeyEventResult.handled;
  }

  void _endDrag() {
    final at = _at;
    _dragging = false;
    widget.onBusy?.call(false);
    _leave();
    if (at != null) widget.onSeek(_pageAt(at));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final session = widget.session;
    final document = session.document;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final at = _at;
        final page = at == null ? null : _pageAt(at);
        final ruler = MouseRegion(
          cursor: SystemMouseCursors.click,
          onHover: (e) {
            if (!_dragging) _point(e.localPosition.dx, width);
          },
          onExit: (_) {
            if (!_dragging) _leave();
          },
          child: GestureDetector(
            key: ReaderScreen.slider,
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) =>
                widget.onSeek(_pageAt(_along(d.localPosition.dx, width))),
            onHorizontalDragStart: (d) {
              _dragging = true;
              widget.onBusy?.call(true);
              _point(d.localPosition.dx, width);
            },
            onHorizontalDragUpdate: (d) => _point(d.localPosition.dx, width),
            onHorizontalDragEnd: (_) => _endDrag(),
            onHorizontalDragCancel: () {
              _dragging = false;
              widget.onBusy?.call(false);
              _leave();
            },
            child: Semantics(
              slider: true,
              label: context.l10n.placeInBook,
              value: context.l10n.percentRead((widget.read * 100).round()),
              child: SizedBox(
                height: _height,
                width: width,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _RulerPainter(
                          chapters: widget.chapters,
                          current: widget.current,
                          read: widget.read,
                          at: at,
                          matches: widget.matches,
                          bookmarks: session.bookmarks,
                          track: tokens.osdTrack,
                          fill: tokens.osdAccent,
                          ink: tokens.osdInk,
                          mark: tokens.accent2,
                          rightToLeft: widget.rightToLeft,
                        ),
                      ),
                    ),
                    if (at != null && page != null)
                      Positioned(
                        bottom: _height + 12,
                        left:
                            ((widget.rightToLeft ? 1 - at : at) * width -
                                    _previewWidth / 2)
                                .clamp(
                                  -40.0,
                                  math.max(-40.0, width - _previewWidth + 40),
                                ),
                        width: _previewWidth,
                        child: IgnorePointer(
                          child: _Preview(
                            thumb: _thumbs[page],
                            thumbSize: _thumbSize(page),
                            chapter: widget
                                .chapters[chapterAt(
                                  widget.chapters,
                                  document.reflowable
                                      ? at
                                      : document.fractionOf(page),
                                )]
                                .title,
                            page: context.l10n.pageOf(page + 1, _count),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
        return FocusRing(
          borderRadius: BorderRadius.circular(8),
          color: tokens.osdInk,
          child: Focus(
            focusNode: widget.focusNode,
            onKeyEvent: _onKey,
            child: ruler,
          ),
        );
      },
    );
  }

  static const _previewWidth = 132.0;
}

/// The page under the pointer on the ruler: its picture, chapter and
/// number.
class _Preview extends StatelessWidget {
  const _Preview({
    required this.thumb,
    required this.thumbSize,
    required this.chapter,
    required this.page,
  });

  final ui.Image? thumb;
  final Size thumbSize;
  final String? chapter;
  final String page;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    return ReaderIsland(
      key: ReaderScreen.rulerPreview,
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: SizedBox.fromSize(
              size: thumbSize,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(tokens.radiusSm),
                child: thumb == null
                    ? ColoredBox(color: tokens.osdTrack)
                    : RawImage(image: thumb, fit: BoxFit.cover),
              ),
            ),
          ),
          const SizedBox(height: 6),
          if (chapter case final chapter?)
            Text(
              chapter,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: text.labelMedium?.copyWith(color: tokens.osdInk),
            ),
          Text(
            page,
            style: text.labelSmall?.copyWith(color: tokens.osdInkMuted),
          ),
        ],
      ),
    );
  }
}

class _RulerPainter extends CustomPainter {
  _RulerPainter({
    required this.chapters,
    required this.current,
    required this.read,
    required this.at,
    required this.matches,
    required this.bookmarks,
    required this.track,
    required this.fill,
    required this.ink,
    required this.mark,
    this.rightToLeft = false,
  });

  final bool rightToLeft;
  final List<Chapter> chapters;
  final int current;
  final double read;
  final double? at;
  final List<double> matches;
  final List<Bookmark> bookmarks;
  final Color track;
  final Color fill;
  final Color ink;
  final Color mark;

  /// Between two chapters, when they are wide enough to spare it.
  static const _gap = 3.0;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn from the start of the book; in a mirror when it starts on the
    // right.
    if (rightToLeft) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final middle = size.height / 2;
    final paint = Paint();
    for (var i = 0; i < chapters.length; i++) {
      final chapter = chapters[i];
      var left = chapter.start * size.width;
      var right = chapter.end * size.width;
      if (right - left > _gap * 3) {
        if (i > 0) left += _gap / 2;
        if (i < chapters.length - 1) right -= _gap / 2;
      }
      final thick = i == current ? 6.0 : 4.0;
      RRect bar(double to) => RRect.fromLTRBR(
        left,
        middle - thick / 2,
        to,
        middle + thick / 2,
        Radius.circular(thick / 2),
      );
      canvas.drawRRect(bar(right), paint..color = track);
      final filled = math.min(right, read * size.width);
      if (filled > left) canvas.drawRRect(bar(filled), paint..color = fill);
    }
    paint
      ..color = mark
      ..strokeWidth = 2;
    for (final m in matches) {
      final x = m * size.width;
      canvas.drawLine(Offset(x, middle - 11), Offset(x, middle - 5), paint);
    }
    paint.color = ink.withValues(alpha: 0.7);
    for (final b in bookmarks) {
      final x = b.at * size.width;
      canvas.drawLine(Offset(x, middle + 5), Offset(x, middle + 11), paint);
    }
    if (at case final at?) {
      final x = at * size.width;
      canvas.drawLine(
        Offset(x, middle - 9),
        Offset(x, middle + 9),
        paint..color = ink,
      );
    }
  }

  @override
  bool shouldRepaint(_RulerPainter old) =>
      old.read != read ||
      old.rightToLeft != rightToLeft ||
      old.at != at ||
      old.current != current ||
      old.chapters != chapters ||
      old.matches != matches ||
      old.bookmarks != bookmarks ||
      old.track != track ||
      old.fill != fill;
}
