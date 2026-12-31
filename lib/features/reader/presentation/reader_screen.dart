import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../api/models/base_item_dto.dart';
import '../../../core/input_kind.dart';
import '../../../core/log.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/window.dart';
import '../../../core/window_size.dart';
import '../../../l10n/l10n.dart';
import '../../../router.dart';
import '../../../widgets/error_retry.dart';
import '../../../widgets/focus_ring.dart';
import '../../../widgets/loading_ring.dart';
import '../../../widgets/osd_panel.dart';
import '../application/chapters.dart';
import '../application/next_book.dart';
import '../application/reader_controller.dart';
import '../application/reader_preferences.dart';
import '../application/reading_direction.dart';
import '../data/book_document.dart';
import '../data/highlight.dart';
import '../data/page_sounds.dart';
import '../data/search.dart';
import '../data/voice_note.dart';
import 'contents_drawer.dart';
import 'display_sheet.dart';
import 'highlight_menu.dart';
import 'page_curl/page_curl_view.dart';
import 'page_zoom.dart';
import 'reader_chrome.dart';
import 'reader_overlays.dart';
import 'search_palette.dart';
import 'share_quote_dialog.dart';
import 'sheet_shape.dart';
import 'spreads.dart';

/// Reads a book page by page, or two pages side by side as an open book
/// when the window is wide enough or the user asks (see [Spreads]): pages
/// turn like paper under the finger (drag on the right half, or the left
/// half to go back; see page_curl/); a tap on the left / right edge or the
/// arrow keys turn them too; a tap in the middle shows or hides the
/// islands ([ReaderChrome]); the chapter ruler at the bottom jumps
/// anywhere. The tools search the book, open the contents and bookmarks,
/// bookmark the page, and set the theme (and an EPUB's type); a tap on a
/// link in an EPUB follows it, with a button to come back. With two pages,
/// the cover has the book's card beside it. docs/guides/reader-overlays.md
/// draws each layer.
///
/// An EPUB's text can be selected: dragged over with a mouse, or held
/// (then dragged) on touch. A menu over it highlights it in a colour, adds
/// a note or a voice note, or copies it; a tap on a highlight brings the
/// same menu back (where its voice note plays, or is deleted).
/// Highlights are listed under Notes in the contents.
///
/// On the last page a card offers the next volume of the book's series
/// ([EndCard]); turning the page on opens it too, in the same screen: the
/// window stays as it was (full screen, the bars), and Back goes where it
/// would have from the first volume.
///
/// On touch (a phone, a tablet) the page is laid out for the whole screen
/// and the bars come over it. The book opens without them; they are hidden
/// and shown together with the system's bars (full screen). With a mouse,
/// full screen (F11, F or its button; Esc leaves it) is the same page over
/// the whole screen, and the islands come with a click or the mouse moved,
/// and fade out when it rests; the mouse wheel
/// turns pages (down: the next one), and so does a swipe of two fingers on a
/// touchpad, one page each (left or up: the next one). On a phone it is always one page at a
/// time ([showsTwoPages]).
///
/// Keys: ← → PgUp PgDn turn pages, Space the next one, Home / End the
/// first / last, G goes to a page, Ctrl+F or / searches (then Enter / F3
/// walk the matches, Shift back), T opens the contents, B bookmarks, A the
/// display settings, F11 or F full screen, ? held shows every key, Esc
/// out of the hints, the search, the selection, full screen, or back;
/// Backspace back, Ctrl+C copies the selection.
class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({super.key, required this.itemId});

  static const backButton = Key('reader.back');
  static const pages = Key('reader.pages');

  /// The page on the left, with two side by side.
  static const leftPage = Key('reader.leftPage');
  static const slider = Key('reader.slider');
  static const pageText = Key('reader.pageText');
  static const chrome = Key('reader.chrome');
  static const contentsButton = Key('reader.contents');
  static const bookmarkButton = Key('reader.bookmark');
  static const displayButton = Key('reader.display');
  static const fullScreenButton = Key('reader.fullScreen');
  static const zoomButton = Key('reader.zoom');
  static const linkBack = Key('reader.linkBack');
  static const contentsTab = Key('reader.contentsTab');
  static const bookmarksTab = Key('reader.bookmarksTab');
  static const fontSmaller = Key('reader.fontSmaller');
  static const fontBigger = Key('reader.fontBigger');
  static const fontSize = Key('reader.fontSize');
  static Key themeChoice(ReaderTheme theme) =>
      Key('reader.theme.${theme.name}');
  static const fontMenu = Key('reader.font');
  static const lineSpacingSmaller = Key('reader.lineSpacingSmaller');
  static const lineSpacingBigger = Key('reader.lineSpacingBigger');
  static const lineSpacing = Key('reader.lineSpacing');
  static const letterSpacingSmaller = Key('reader.letterSpacingSmaller');
  static const letterSpacingBigger = Key('reader.letterSpacingBigger');
  static const letterSpacing = Key('reader.letterSpacing');
  static Key justifyChoice({required bool justify}) =>
      Key('reader.justify.$justify');
  static Key layoutChoice(PageLayout layout) =>
      Key('reader.layout.${layout.name}');
  static Key directionChoice({required bool rightToLeft}) =>
      Key('reader.direction.${rightToLeft ? 'manga' : 'western'}');
  static const notesTab = Key('reader.notesTab');
  static const highlightMenu = Key('reader.highlightMenu');
  static Key highlightColor(HighlightColor color) =>
      Key('reader.highlight.${color.name}');
  static const noteButton = Key('reader.note');
  static const copyButton = Key('reader.copy');
  static const shareButton = Key('reader.share');
  static const removeHighlightButton = Key('reader.removeHighlight');
  static const noteField = Key('reader.noteField');
  static const recordVoiceButton = Key('reader.recordVoice');
  static const playVoiceButton = Key('reader.playVoice');
  static const deleteVoiceButton = Key('reader.deleteVoice');
  static const saveRecordingButton = Key('reader.saveRecording');
  static const pageSoundSwitch = Key('reader.pageSound');
  static const searchButton = Key('reader.search');
  static const shortcutsButton = Key('reader.shortcuts');
  static const previousButton = Key('reader.previous');
  static const nextButton = Key('reader.next');
  static const chapterText = Key('reader.chapter');
  static const chapterLeftText = Key('reader.chapterLeft');
  static const percentText = Key('reader.percent');
  static const rulerPreview = Key('reader.rulerPreview');
  static const coverCard = Key('reader.coverCard');
  static const coverStart = Key('reader.coverStart');
  static const coverContents = Key('reader.coverContents');
  static const ribbon = Key('reader.ribbon');

  /// A picture of a page, placed on its sheet by the book's page.
  static const picture = Key('reader.picture');
  static const hints = Key('reader.hints');
  static const searchPalette = Key('reader.searchPalette');
  static const searchField = Key('reader.searchField');
  static const searchCount = Key('reader.searchCount');
  static Key searchResult(int index) => Key('reader.searchResult.$index');
  static const matchNavigator = Key('reader.matches');
  static const matchText = Key('reader.matchText');
  static const previousMatchButton = Key('reader.previousMatch');
  static const nextMatchButton = Key('reader.nextMatch');
  static const closeMatchesButton = Key('reader.closeMatches');
  static const goToPageField = Key('reader.goToPageField');
  static const goToPageButton = Key('reader.goToPage');
  static const endCard = Key('reader.endCard');
  static const readNextButton = Key('reader.readNext');
  static const closeBookButton = Key('reader.closeBook');
  static const hideEndButton = Key('reader.hideEnd');

  /// Part of the width, at each side, where a tap turns the page.
  static const edge = 0.25;

  /// The room left around the page for the islands, with a mouse. (The
  /// paper and the desk around it are the theme's: [ReaderTheme].)
  static const margin = EdgeInsets.fromLTRB(16, 76, 16, 104);

  /// The room around two pages on touch, inside the system's bars: the
  /// reader's bars come over them instead. One page has no room around it:
  /// its sheet is the whole screen.
  static const touchMargin = EdgeInsets.all(8);

  /// The least between an EPUB's text and the system's bars or notch, when
  /// the sheet is the whole screen.
  static const _clearance = 8.0;

  /// The widest an EPUB's lines get when the sheet is the whole screen (a
  /// phone on its side, a tablet): longer ones are hard to follow.
  static const maxLineWidth = 640.0;

  final String itemId;

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen>
    with SingleTickerProviderStateMixin {
  final _curl = GlobalKey<PageCurlViewState>();
  final _scaffold = GlobalKey<ScaffoldState>();
  bool _chromeVisible = true;

  /// The window, read once: dispose gives the system's bars back, and a
  /// provider cannot be read there.
  late final AppWindow _window = ref.read(appWindowProvider);

  /// Whether this screen made the window full screen (on touch: hid the
  /// system's bars).
  bool _fullScreen = false;

  /// The page is the whole screen and the bars come over it, shown and
  /// hidden by hand: on touch, and on a TV (its remote's center brings
  /// them). With a mouse, only in full screen, and they fade by themselves.
  static bool _paged(BuildContext context) =>
      inputKind(context) != InputKind.pointer;

  bool get _remote => inputKind(context) == InputKind.remote;

  /// Shows or hides the bars; on touch the system's too (full screen).
  /// Hidden, they keep no focus: the keys go back to the page.
  void _showChrome(bool visible) {
    if (!visible && _chromeFocus.hasFocus) _focus.requestFocus();
    setState(() => _chromeVisible = visible);
    if (_paged(context)) {
      _fullScreen = !visible;
      _window.isFullScreen = _fullScreen;
    }
    if (visible) _hideLater();
  }

  /// In or out of full screen. On touch it goes with the bars; with a mouse
  /// the bars go as it comes in, and a click brings them over the page.
  void _toggleFullScreen() {
    if (_paged(context)) return _showChrome(_fullScreen);
    final value = !_fullScreen;
    _hide?.cancel();
    setState(() {
      _fullScreen = value;
      _chromeVisible = !value;
    });
    _window.isFullScreen = value;
  }

  StreamSubscription<bool>? _windowChanges;

  /// Out of full screen without the reader (Esc in a browser): the bars
  /// come back, and the button shows the way in again.
  void _onFullScreen(bool fullScreen) {
    if (fullScreen || !_fullScreen) return;
    _hide?.cancel();
    setState(() {
      _fullScreen = false;
      _chromeVisible = true;
    });
  }

  // --- The islands fading out in full screen ---------------------------------

  /// In full screen with a mouse, the islands go once the mouse rests this
  /// long (not while it is over one of them, or a menu is open).
  static const hideAfter = Duration(seconds: 3);
  Timer? _hide;

  /// The pointer is over an island, or drags the ruler.
  bool _busy = false;

  void _hideLater() {
    _hide?.cancel();
    if (!_fullScreen || _paged(context) || _busy || _hints) return;
    _hide = Timer(hideAfter, () {
      if (!mounted || _busy || _hints || !_fullScreen) return;
      if (ModalRoute.of(context)?.isCurrent == false) return _hideLater();
      setState(() => _chromeVisible = false);
    });
  }

  void _onMouseMove(PointerHoverEvent event) {
    if (!_fullScreen || _paged(context)) return;
    if (!_chromeVisible) setState(() => _chromeVisible = true);
    _hideLater();
  }

  void _setBusy(bool busy) {
    _busy = busy;
    busy ? _hide?.cancel() : _hideLater();
  }

  // --- Shortcut hints --------------------------------------------------------

  /// Each control shows its key: while ? is held, or after its button.
  bool _hints = false;

  /// The key held for the hints: its release hides them (the ? itself may
  /// be gone by then, Shift let go first).
  PhysicalKeyboardKey? _hintKey;

  void _setHints(bool shown) {
    if (shown == _hints) return;
    _hintKey = shown ? _hintKey : null;
    setState(() => _hints = shown);
    shown ? _hide?.cancel() : _hideLater();
  }

  // --- Search ------------------------------------------------------------------

  /// The search's matches, and the one shown; null when there is none.
  SearchChoice? _matches;

  Future<void> _search(ReaderSession session) async {
    if (!session.document.searchable) return;
    _setHints(false);
    _rememberOpener();
    final choice = await showSearchPalette(
      context,
      document: session.document,
      chapters: _chaptersOf(session),
      query: _matches?.query ?? '',
    );
    _refocus();
    if (choice == null || !mounted) return;
    // On a TV the reading goes on there, the matches' arrows with the
    // focus (MatchNavigator).
    if (_remote) _showChrome(false);
    setState(() => _matches = choice);
    _controller.goToFraction(choice.hit.fraction);
  }

  /// The next match ([by] 1) or the previous one (-1), round the book.
  void _stepMatch(int by) {
    final matches = _matches;
    if (matches == null) return;
    final count = matches.hits.length;
    final next = SearchChoice(
      matches.query,
      matches.hits,
      (matches.index + by) % count,
    );
    setState(() => _matches = next);
    _controller.goToFraction(next.hit.fraction);
  }

  void _closeMatches() {
    setState(() => _matches = null);
    // Its buttons may have had the focus.
    _focus.requestFocus();
  }

  /// The matches as marks on the pages (an EPUB's; a PDF's text is
  /// PDFium's, not laid out here): the one shown stronger.
  List<PageMark> _matchMarks() {
    final matches = _matches;
    if (matches == null) return const [];
    final color = context.tokens.accent2;
    return [
      for (final (i, hit) in matches.hits.indexed)
        if (hit.range case final range?)
          PageMark(
            range.start,
            range.end,
            color.withValues(alpha: i == matches.index ? 0.6 : 0.3),
          ),
    ];
  }

  // --- Chapters ----------------------------------------------------------------

  List<TocEntry>? _chaptersFrom;
  List<Chapter> _chapters = const [Chapter(null, 0, 1)];

  /// The book's chapters, cut again only when its contents change.
  List<Chapter> _chaptersOf(ReaderSession session) {
    if (!identical(session.contents, _chaptersFrom)) {
      _chaptersFrom = session.contents;
      _chapters = chaptersOf(session.contents);
    }
    return _chapters;
  }

  void _openContents() {
    _setHints(false);
    _rememberOpener();
    _scaffold.currentState?.openDrawer();
  }

  /// The control that opened a sheet, the contents or the search (on a
  /// TV, in the bars), to give the focus back to when it closes.
  FocusNode? _opener;

  void _rememberOpener() {
    final focused = FocusManager.instance.primaryFocus;
    _opener = focused != null && _chromeFocus.hasFocus ? focused : null;
  }

  /// Back from a sheet, the contents or the search: the keys go to the
  /// page; on a TV with the bars still up, to the control that opened it.
  void _refocus() {
    final opener = _opener;
    _opener = null;
    if (!mounted) return;
    if (_remote && _chromeVisible && opener?.context != null) {
      return opener!.requestFocus();
    }
    _focus.requestFocus();
  }

  /// A remote goes into the bars: they show, the focus on the ruler (the
  /// first control, in a book of one page), once they can take it.
  void _enterChrome() {
    void focus() {
      if (!mounted || !_chromeVisible) return;
      final target = _rulerFocus.context != null
          ? _rulerFocus
          : _chromeFocus.traversalDescendants.firstOrNull;
      target?.requestFocus();
    }

    if (_chromeVisible) return focus();
    _showChrome(true);
    WidgetsBinding.instance.addPostFrameCallback((_) => focus());
  }

  Future<void> _goToPage(ReaderSession session) async {
    if (session.pageCount == 0) return;
    _setHints(false);
    final page = await showDialog<int>(
      context: context,
      builder: (_) => GoToPageDialog(
        count: session.pageCount,
        pageAt: session.document.pageAt,
      ),
    );
    _refocus();
    if (page != null) _controller.goTo(page);
  }

  /// The system's bars and notch, as large as they have been in this
  /// orientation: hiding the bars must not move the page, which for an EPUB
  /// would lay the whole book out again.
  EdgeInsets _insets = EdgeInsets.zero;
  Orientation? _insetsFor;

  EdgeInsets _systemInsets(BuildContext context) {
    final now = MediaQuery.viewPaddingOf(context);
    final orientation = MediaQuery.orientationOf(context);
    if (orientation != _insetsFor) {
      _insetsFor = orientation;
      _insets = now;
    } else {
      _insets = EdgeInsets.fromLTRB(
        math.max(_insets.left, now.left),
        math.max(_insets.top, now.top),
        math.max(_insets.right, now.right),
        math.max(_insets.bottom, now.bottom),
      );
    }
    return _insets;
  }

  /// The keys go to the book. Asked for when it appears (autofocus alone
  /// loses to whatever held focus while the route was coming in) and
  /// again on any click or touch on the page.
  final _focus = FocusNode(debugLabel: 'reader', skipTraversal: true);
  bool _focusAsked = false;

  /// Around the bars: whether one of their controls has the focus.
  final _chromeFocus = FocusNode(
    debugLabel: 'reader bars',
    canRequestFocus: false,
    skipTraversal: true,
  );

  /// The chapter ruler's, where a remote enters the bars.
  final _rulerFocus = FocusNode(debugLabel: 'ruler');

  /// Voice notes play here; read once, as [_window] (dispose stops it).
  late final NotePlayer _voices = ref.read(notePlayerProvider);

  /// The page sounds, read at the start for dispose to silence them.
  PageSounds? _rubbing;

  @override
  void initState() {
    super.initState();
    _window.staysOn = true;
    _windowChanges = _window.fullScreenChanges.listen(_onFullScreen);
    _voices; // Read now: dispose cannot.
    // The buttons on the page show play or stop.
    _voices.playing.addListener(_voiceChanged);
    _rubbing = ref.read(pageSoundsProvider);
  }

  @override
  void dispose() {
    // A voice note does not go on playing past the book.
    _voices.playing.removeListener(_voiceChanged);
    unawaited(_voices.stop());
    _rubbing?.stopRubbing();
    _window.staysOn = false;
    unawaited(_windowChanges?.cancel());
    if (_fullScreen) _window.isFullScreen = false;
    _focus.dispose();
    _chromeFocus.dispose();
    _rulerFocus.dispose();
    _wheelRest?.cancel();
    _hide?.cancel();
    _centerTap?.cancel();
    _zoomAnimation.dispose();
    _zoom.dispose();
    super.dispose();
  }

  ReaderController get _controller =>
      ref.read(readerControllerProvider(widget.itemId).notifier);

  /// Saves the place, then leaves.
  Future<void> _close() async {
    await _controller.close();
    if (mounted && context.canPop()) context.pop();
  }

  // --- On to the next book ----------------------------------------------------

  /// The next volume of the series, as last built: asked for once the
  /// reader nears the end (see [_askAhead]); null before, and without one.
  AsyncValue<BaseItemDto?>? _nextAsked;
  BaseItemDto? get _nextBook => _nextAsked?.value;

  /// The end card was hidden, for this book.
  bool _endHidden = false;

  /// On the way to the next book: keys held down, or a tap on the card
  /// while the place is saved, do not go twice.
  bool _goingOn = false;

  /// How many pages before the last the next volume is asked for: the end
  /// card is ready when the last page shows.
  static const _askAhead = 4;

  /// Goes on to the next volume, when there is one: this book's place
  /// saved, its reading direction carried over (a manga's volumes all read
  /// the same way), unless the next has its own.
  Future<void> _readNext() async {
    final next = _nextBook;
    if (next == null || _goingOn) return;
    _goingOn = true;
    final from = widget.itemId;
    await _controller.close();
    final chosen = _directions?[from];
    if (chosen != null && _directions?[next.id] == null) {
      unawaited(
        ref
            .read(readingDirectionsProvider.notifier)
            .set(next.id, rightToLeft: chosen),
      );
    }
    if (!mounted || widget.itemId != from) return;
    // The route's page is kept, the book in it replaced (didUpdateWidget):
    // no transition, and the window as it was.
    context.replace(Routes.read(next.id));
  }

  @override
  void didUpdateWidget(ReaderScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.itemId == oldWidget.itemId) return;
    // Another book in this screen (_readNext): what was the last one's
    // goes. The window, full screen and the bars stay as they were.
    unawaited(_voices.stop());
    _clearSelection();
    _matches = null;
    _opener = null;
    _spreads = null;
    _spread = 0;
    _shown = null;
    // Its pages are cut for the sheet, even one of the same size.
    _laidOutFor = null;
    _chaptersFrom = null;
    _nextAsked = null;
    _endHidden = false;
    _goingOn = false;
    _isZoomed = false;
    _setZoom(PageZoom.none);
  }

  /// Pages turn at rest: a zoomed one goes back first.
  void _next() {
    _setZoom(PageZoom.none);
    _curl.currentState?.turnNext();
  }

  void _previous() {
    _setZoom(PageZoom.none);
    _curl.currentState?.turnPrevious();
  }

  /// The book is read from right to left (a manga), as last built: the
  /// next page is the one on the left.
  bool _rightToLeft = false;

  /// The page toward the left of the screen: the previous one, or in a
  /// book read from right to left the next.
  void _towardLeft() => _rightToLeft ? _next() : _previous();
  void _towardRight() => _rightToLeft ? _previous() : _next();

  // --- Zoom -----------------------------------------------------------------

  /// How far the page is zoomed in. Only a book of fixed pages (a comic, a
  /// PDF) zooms: an EPUB's type has its own size.
  final _zoom = ValueNotifier(PageZoom.none);

  /// Whether the book shown can zoom, as last built.
  bool _zoomable = false;

  /// [_zoom] is zoomed in; kept for the build (the button, the cursor),
  /// which runs again only when this changes, not at every step of a pinch.
  bool _isZoomed = false;

  /// A mouse button is down on a zoomed page, dragging it.
  bool _grabbing = false;

  /// Over a zoomed page, a hand: open, closed while the mouse drags it.
  MouseCursor get _zoomCursor => !_isZoomed
      ? MouseCursor.defer
      : _grabbing
      ? SystemMouseCursors.grabbing
      : SystemMouseCursors.grab;

  /// The spread that was zoomed: another one showing (the ruler, the
  /// contents) is at rest.
  int? _zoomedSpread;

  late final AnimationController _zoomAnimation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  )..addListener(_onZoomTick);
  PageZoom _zoomFrom = PageZoom.none;
  PageZoom _zoomTarget = PageZoom.none;

  void _onZoomTick() => _showZoom(
    PageZoom.lerp(
      _zoomFrom,
      _zoomTarget,
      Curves.easeOutCubic.transform(_zoomAnimation.value),
    ),
  );

  void _showZoom(PageZoom zoom) {
    _zoom.value = zoom;
    if (zoom.zoomed) _zoomedSpread = _spread;
    if (zoom.zoomed != _isZoomed && mounted) {
      setState(() => _isZoomed = zoom.zoomed);
    }
  }

  /// Zooms to [zoom] at once, stopping any zoom on its way.
  void _setZoom(PageZoom zoom) {
    _zoomAnimation.stop();
    _showZoom(zoom);
  }

  /// Zooms to [zoom] over a moment (at once, with reduced motion).
  void _animateZoom(PageZoom zoom) {
    if (MediaQuery.disableAnimationsOf(context)) return _setZoom(zoom);
    _zoomFrom = _zoom.value;
    _zoomTarget = zoom;
    unawaited(_zoomAnimation.forward(from: 0));
  }

  /// The view the page is zoomed in: the page, or the spread.
  Size get _zoomView => _curl.currentState?.viewSize ?? Size.zero;

  /// [global] in the view; its middle when not known.
  Offset _inZoomView(Offset? global) {
    final view = _zoomView;
    final at = global == null ? null : _curl.currentState?.toView(global);
    return at ?? view.center(Offset.zero);
  }

  /// [factor] times further in (out, below 1), about [global] (the middle of
  /// the page when null).
  void _zoomBy(double factor, {Offset? at, bool animate = true}) {
    final zoom = _zoom.value;
    final next = zoom
        .zoomTo(zoom.scale * factor, _inZoomView(at), _zoomView)
        .settled;
    animate ? _animateZoom(next) : _setZoom(next);
  }

  /// In to read a balloon at [global], or back to the whole page.
  void _toggleZoom({Offset? at}) {
    if (_zoom.value.zoomed) return _animateZoom(PageZoom.none);
    _animateZoom(
      PageZoom.none.zoomTo(PageZoom.tapScale, _inZoomView(at), _zoomView),
    );
  }

  /// The zoom button: in, the bars out of the way on touch and a TV (the
  /// page is what is wanted), or back.
  void _zoomButton() {
    final zoomingIn = !_zoom.value.zoomed;
    _toggleZoom();
    if (zoomingIn && _paged(context) && _chromeVisible) _showChrome(false);
  }

  /// Moves a zoomed page by [delta] (as a finger drags it).
  void _panZoom(Offset delta, {bool animate = false}) {
    final next = _zoom.value.panBy(delta, _zoomView);
    animate ? _animateZoom(next) : _setZoom(next);
  }

  /// An arrow on a zoomed page: it moves a quarter of the view that way;
  /// left and right, already at the page's edge, turn the page.
  void _zoomArrow(LogicalKeyboardKey key, KeyEvent event) {
    final view = _zoomView;
    final zoom = _zoom.value;
    final across = view.width / 4;
    final down = view.height / 4;
    if (key == LogicalKeyboardKey.arrowLeft) {
      if (!zoom.atLeft(view)) return _panZoom(Offset(across, 0), animate: true);
      if (event is KeyDownEvent) _towardLeft();
    } else if (key == LogicalKeyboardKey.arrowRight) {
      if (!zoom.atRight(view)) {
        return _panZoom(Offset(-across, 0), animate: true);
      }
      if (event is KeyDownEvent) _towardRight();
    } else if (key == LogicalKeyboardKey.arrowUp) {
      _panZoom(Offset(0, down), animate: true);
    } else if (key == LogicalKeyboardKey.arrowDown) {
      _panZoom(Offset(0, -down), animate: true);
    }
  }

  /// Fingers on the page, where each is (global): two pinch it.
  final _fingers = <int, Offset>{};

  /// The pinch under way: the zoom it began at, the point between the
  /// fingers then, and how far apart they were.
  PageZoom? _pinchFrom;
  Offset _pinchFocal = Offset.zero;
  double _pinchSpan = 0;

  /// The one pointer moving a zoomed page, and where it last was.
  int? _panPointer;
  Offset _panAt = Offset.zero;
  double _panTravel = 0;

  /// This gesture zoomed or moved the page: when it ends, it is no tap.
  bool _gestureZoomed = false;

  bool get _pinching => _pinchFrom != null;

  void _zoomPointerDown(PointerDownEvent event) {
    if (!_zoomable) return;
    if (_fingers.isEmpty && _panPointer == null) {
      _gestureZoomed = false;
      _panTravel = 0;
    }
    if (event.kind == PointerDeviceKind.touch ||
        event.kind == PointerDeviceKind.stylus) {
      _fingers[event.pointer] = event.position;
      if (_fingers.length == 2) return _startPinch();
    }
    if (_isZoomed &&
        _panPointer == null &&
        !_pinching &&
        (event.kind != PointerDeviceKind.mouse ||
            event.buttons == kPrimaryButton)) {
      _panPointer = event.pointer;
      _panAt = event.position;
      if (event.kind == PointerDeviceKind.mouse) {
        setState(() => _grabbing = true);
      }
    }
  }

  void _startPinch() {
    // A page being turned falls back: two fingers zoom.
    _curl.currentState?.cancelDrag();
    _zoomAnimation.stop();
    _panPointer = null;
    final [a, b, ...] = _fingers.values.toList();
    _pinchFrom = _zoom.value;
    _pinchFocal = (a + b) / 2;
    _pinchSpan = (a - b).distance;
    _gestureZoomed = true;
  }

  void _zoomPointerMove(PointerMoveEvent event) {
    if (_fingers.containsKey(event.pointer)) {
      _fingers[event.pointer] = event.position;
    }
    if ((_pinchFrom, _fingers.length) case (final from?, >= 2)) {
      if (_pinchSpan == 0) return;
      final [a, b, ...] = _fingers.values.toList();
      _setZoom(
        from.pinch(
          from: _inZoomView(_pinchFocal),
          to: _inZoomView((a + b) / 2),
          factor: (a - b).distance / _pinchSpan,
          view: _zoomView,
        ),
      );
      return;
    }
    if (event.pointer != _panPointer) return;
    final delta = event.position - _panAt;
    _panAt = event.position;
    _panTravel += delta.distance;
    if (_panTravel > kTouchSlop) _gestureZoomed = true;
    _panZoom(delta);
  }

  void _zoomPointerUp(PointerEvent event) {
    _fingers.remove(event.pointer);
    if (event.pointer == _panPointer) {
      _panPointer = null;
      if (_grabbing) setState(() => _grabbing = false);
    }
    if (_pinching && _fingers.length < 2) {
      _pinchFrom = null;
      final settled = _zoom.value.settled;
      if (settled != _zoom.value) _animateZoom(settled);
      // A finger left down moves the page on.
      if (_fingers.length == 1 && settled.zoomed) {
        _panPointer = _fingers.keys.single;
        _panAt = _fingers.values.single;
      }
    }
  }

  /// A touchpad's two fingers: the zoom they began at, where they were,
  /// and whether they zoom (a pinch, or moving a zoomed page) rather than
  /// turn a page.
  PageZoom? _padFrom;
  Offset _padAt = Offset.zero;
  bool _padZooms = false;

  /// This touchpad gesture zoomed with Ctrl held, as Ctrl and the wheel
  /// do: the rest of it neither turns nor moves the page.
  bool _padControl = false;

  void _onPadStart(PointerPanZoomStartEvent event) {
    _swipeTurned = false;
    if (!_zoomable) return;
    _zoomAnimation.stop();
    _padFrom = _zoom.value;
    _padAt = event.position;
    _padZooms = _isZoomed;
    _padControl = false;
  }

  void _onPadEnd(PointerPanZoomEndEvent event) {
    if (_padFrom != null && (_padZooms || _padControl)) {
      final settled = _zoom.value.settled;
      if (settled != _zoom.value) _animateZoom(settled);
    }
    _padFrom = null;
  }

  /// Two quick taps in the middle zoom; one shows or hides the bars, once
  /// it is clear no second is coming.
  Timer? _centerTap;
  Offset? _centerTapAt;

  void _onCenterTap(Offset global) {
    final first = _centerTapAt;
    if (first != null &&
        (_centerTap?.isActive ?? false) &&
        (global - first).distance < kDoubleTapSlop) {
      _centerTap?.cancel();
      _centerTapAt = null;
      return _toggleZoom(at: global);
    }
    _centerTapAt = global;
    _centerTap?.cancel();
    _centerTap = Timer(kDoubleTapTimeout, () {
      _centerTapAt = null;
      if (mounted) _showChrome(!_chromeVisible);
    });
  }

  /// Book [session]'s direction: as the user chose it for this book, or
  /// as the book says. Never for an EPUB, whose lines run left to right.
  bool _readsRightToLeft(ReaderSession session) {
    final document = session.document;
    if (document.reflowable) return false;
    return _directions?[widget.itemId] ?? document.rightToLeft;
  }

  /// The directions chosen per book, as last built.
  Map<String, bool>? _directions;

  /// Wheel travel not yet turned into a page, in logical pixels.
  double _wheel = 0;

  /// Set right after the wheel turns a page: a touchpad sends many small
  /// scrolls, and one flick of a wheel several notches, for a single turn.
  Timer? _wheelRest;

  /// How far the wheel goes for one page: about one notch.
  static const _wheelStep = 40.0;
  static const _wheelPause = Duration(milliseconds: 250);

  /// A touchpad swipe already turned its page.
  bool _swipeTurned = false;

  /// How far two fingers go on a touchpad to turn a page.
  static const _swipeStep = 60.0;

  /// Two fingers on a touchpad turn one page per swipe, as they would move
  /// the page: left or up the next, right or down the previous (right the
  /// next in a book read from right to left). (Its
  /// scrolls are not wheel turns: Flutter hands them over as a pan.)
  void _onSwipe(PointerPanZoomUpdateEvent event) {
    if (_padFrom != null) {
      final keyboard = HardwareKeyboard.instance;
      final control = keyboard.isControlPressed || keyboard.isMetaPressed;
      if (control || _padControl) {
        _padControl = true;
        // Let go of Ctrl halfway: the rest of the gesture does nothing.
        if (!control) return;
        // Ctrl and two fingers zoom about the pointer, as Ctrl and the
        // wheel do: a touchpad's scroll comes here as a pan (the way the
        // fingers go, against a wheel's), never as the wheel's events.
        final d = event.panDelta;
        final zoom = _zoom.value;
        return _setZoom(
          zoom.zoomTo(
            zoom.scale * wheelZoomFactor(-(d.dy != 0 ? d.dy : d.dx)),
            _inZoomView(_padAt),
            _zoomView,
          ),
        );
      }
    }
    if (_padFrom case final from?) {
      // A pinch, or two fingers on a zoomed page: the zoom, not a turn.
      if (!_padZooms && !_swipeTurned && (event.scale - 1).abs() > 0.02) {
        _padZooms = true;
      }
      if (_padZooms) {
        final at = _inZoomView(_padAt);
        return _setZoom(
          from.pinch(
            from: at,
            to: at + event.pan,
            factor: event.scale,
            view: _zoomView,
          ),
        );
      }
    }
    if (_swipeTurned) return;
    final pan = event.pan;
    final along = pan.dx.abs() > pan.dy.abs() ? pan.dx : pan.dy;
    if (along.abs() < _swipeStep) return;
    _swipeTurned = true;
    // Sideways, the page moves with the fingers: in a book read from right
    // to left, a swipe to the right brings the next.
    final sideways = pan.dx.abs() > pan.dy.abs();
    (along < 0) != (sideways && _rightToLeft) ? _next() : _previous();
  }

  /// The wheel turns pages: down (or right) the next, up the previous.
  /// With Ctrl it zooms, about the pointer; on a zoomed page it moves it.
  void _onPointerSignal(PointerSignalEvent event) {
    if (event is PointerScaleEvent && _zoomable) {
      // A browser's pinch on a touchpad.
      GestureBinding.instance.pointerSignalResolver.register(event, (event) {
        _zoomBy(
          (event as PointerScaleEvent).scale,
          at: event.position,
          animate: false,
        );
      });
      return;
    }
    if (event is! PointerScrollEvent) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (event) {
      final delta = (event as PointerScrollEvent).scrollDelta;
      final keyboard = HardwareKeyboard.instance;
      if (_zoomable && (keyboard.isControlPressed || keyboard.isMetaPressed)) {
        return _zoomBy(
          wheelZoomFactor(delta.dy != 0 ? delta.dy : delta.dx),
          at: event.position,
        );
      }
      if (_isZoomed) return _panZoom(-delta);
      if (_wheelRest?.isActive ?? false) return;
      _wheel += delta.dy != 0 ? delta.dy : delta.dx;
      if (_wheel.abs() < _wheelStep) return;
      final forward = _wheel > 0;
      _wheel = 0;
      _wheelRest = Timer(_wheelPause, () {});
      forward ? _next() : _previous();
    });
  }

  /// The arrows, and a remote's center (some send Enter).
  static final _remoteKeys = {
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowRight,
    LogicalKeyboardKey.select,
    LogicalKeyboardKey.enter,
    LogicalKeyboardKey.numpadEnter,
  };

  /// A remote's arrows and center: with the focus on the page, left and
  /// right turn it (as the keys do) and the others bring the bars, the
  /// focus in them; with it on a control (the bars, the matches), they
  /// move between the controls and press them. Null: the key does what it
  /// does on a keyboard.
  KeyEventResult? _onRemote(KeyEvent event) {
    final key = event.logicalKey;
    if (!_remoteKeys.contains(key)) return null;
    if (!_focus.hasPrimaryFocus) return KeyEventResult.ignored;
    if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowRight) {
      return null;
    }
    // A zoomed page: all four arrows move it.
    if (_isZoomed &&
        (key == LogicalKeyboardKey.arrowUp ||
            key == LogicalKeyboardKey.arrowDown)) {
      return null;
    }
    if (event is KeyDownEvent) _enterChrome();
    return KeyEventResult.handled;
  }

  KeyEventResult _onKey(ReaderSession session, KeyEvent event) {
    if (_remote) {
      if (_onRemote(event) case final result?) return result;
    }
    if (event is KeyUpEvent) {
      if (event.physicalKey != _hintKey) return KeyEventResult.ignored;
      _setHints(false);
      return KeyEventResult.handled;
    }
    final key = event.logicalKey;
    final down = event is KeyDownEvent;
    final keyboard = HardwareKeyboard.instance;
    final control = keyboard.isControlPressed || keyboard.isMetaPressed;
    // By the character typed: where ? and / are depends on the layout.
    if (event.character == '?' && inputKind(context) == InputKind.pointer) {
      if (down) {
        _hintKey = event.physicalKey;
        _setHints(true);
      }
      return KeyEventResult.handled;
    }
    if (_hints && key == LogicalKeyboardKey.escape) {
      if (down) _setHints(false);
      return KeyEventResult.handled;
    }
    if (_matches != null && _menuRange == null) {
      if (key == LogicalKeyboardKey.escape) {
        if (down) _closeMatches();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.enter ||
          key == LogicalKeyboardKey.numpadEnter ||
          key == LogicalKeyboardKey.f3) {
        _stepMatch(keyboard.isShiftPressed ? -1 : 1);
        return KeyEventResult.handled;
      }
    }
    if ((control && key == LogicalKeyboardKey.keyF) ||
        (!control && event.character == '/')) {
      if (down) unawaited(_search(session));
      return KeyEventResult.handled;
    }
    if (_menuRange != null) {
      if (key == LogicalKeyboardKey.escape) {
        setState(_clearSelection);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyC &&
          HardwareKeyboard.instance.isControlPressed) {
        if (event is KeyDownEvent) unawaited(_copy());
        return KeyEventResult.handled;
      }
    }
    // + and - by the character typed: where they are depends on the
    // layout; the keypad's too.
    if (_zoomable) {
      final zoomIn =
          event.character == '+' ||
          event.character == '=' ||
          key == LogicalKeyboardKey.numpadAdd;
      final zoomOut =
          event.character == '-' || key == LogicalKeyboardKey.numpadSubtract;
      if (zoomIn || zoomOut) {
        if (event is! KeyUpEvent) {
          _zoomBy(zoomIn ? PageZoom.step : 1 / PageZoom.step);
        }
        return KeyEventResult.handled;
      }
      if (!control &&
          (key == LogicalKeyboardKey.digit0 ||
              key == LogicalKeyboardKey.numpad0)) {
        if (down) _animateZoom(PageZoom.none);
        return KeyEventResult.handled;
      }
    }
    // Ctrl with another key is the app's, or the system's.
    if (control) return KeyEventResult.ignored;
    if (_isZoomed) {
      if (key == LogicalKeyboardKey.arrowLeft ||
          key == LogicalKeyboardKey.arrowRight ||
          key == LogicalKeyboardKey.arrowUp ||
          key == LogicalKeyboardKey.arrowDown) {
        _zoomArrow(key, event);
        return KeyEventResult.handled;
      }
      // Esc lets go of the zoom before it leaves anything.
      if (key == LogicalKeyboardKey.escape) {
        if (down) _animateZoom(PageZoom.none);
        return KeyEventResult.handled;
      }
    }
    // The arrows go the way they point; Page Down and the space bar always
    // to the next page.
    if (key == LogicalKeyboardKey.arrowRight) {
      _towardRight();
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      _towardLeft();
    } else if (key == LogicalKeyboardKey.pageDown ||
        key == LogicalKeyboardKey.space) {
      _next();
    } else if (key == LogicalKeyboardKey.pageUp) {
      _previous();
    } else if (key == LogicalKeyboardKey.home) {
      _controller.goTo(0);
    } else if (key == LogicalKeyboardKey.end) {
      _controller.goTo(session.pageCount - 1);
    } else if (key == LogicalKeyboardKey.keyG) {
      if (down) unawaited(_goToPage(session));
    } else if (key == LogicalKeyboardKey.keyT) {
      if (down) _openContents();
    } else if (key == LogicalKeyboardKey.keyB) {
      if (down) unawaited(_controller.toggleBookmark());
    } else if (key == LogicalKeyboardKey.keyA) {
      if (down) unawaited(_showDisplaySettings(session));
    } else if (key == LogicalKeyboardKey.f11 ||
        key == LogicalKeyboardKey.keyF) {
      if (event is KeyDownEvent) _toggleFullScreen();
    } else if (key == LogicalKeyboardKey.escape &&
        _fullScreen &&
        !_paged(context)) {
      if (event is KeyDownEvent) _toggleFullScreen();
    } else if (key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.backspace) {
      if (event is KeyDownEvent) unawaited(_close());
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  ReaderPreferences get _prefs =>
      ref.watch(readerPreferencesProvider).value ?? const ReaderPreferences();

  ReaderTheme get _theme => _prefs.theme;

  /// The paper's sounds, when the user wants them (made ready on first
  /// use, so the first turn is not late).
  PageSounds? get _sounds {
    if (!ref.read(pageSoundsAvailableProvider) || !_prefs.pageSound) {
      return null;
    }
    final sounds = ref.read(pageSoundsProvider);
    if (!_soundsReady) {
      _soundsReady = true;
      sounds.warmUp();
    }
    return sounds;
  }

  bool _soundsReady = false;

  @override
  Widget build(BuildContext context) {
    final provider = readerControllerProvider(widget.itemId);
    final session = ref.watch(provider);
    _directions = ref.watch(readingDirectionsProvider).value;
    final nearEnd = switch (session) {
      AsyncData(value: final s) =>
        s.pageCount > 0 && s.page >= s.pageCount - 1 - _askAhead,
      _ => false,
    };
    _nextAsked = nearEnd ? ref.watch(nextBookProvider(widget.itemId)) : null;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        // The system's Back (Android) closes the contents first: this scope
        // keeps the route, so the drawer's own Back never runs.
        final scaffold = _scaffold.currentState;
        if (scaffold != null && scaffold.isDrawerOpen) {
          scaffold.closeDrawer();
        } else if (_remote && _matches != null) {
          // A remote's Back steps out: the matches, then the bars, then
          // the book.
          _closeMatches();
        } else if (_remote && _chromeVisible) {
          _showChrome(false);
        } else if (_isZoomed) {
          // Back lets go of the zoom before it leaves the book.
          _animateZoom(PageZoom.none);
        } else {
          unawaited(_close());
        }
      },
      child: Scaffold(
        key: _scaffold,
        backgroundColor: _theme.desk,
        drawer: switch (session) {
          AsyncData(value: final session) => ContentsDrawer(
            session: session,
            onGoTo: (fraction) {
              // On a TV the reading goes on there, without the bars.
              if (_remote) {
                _opener = null;
                _showChrome(false);
              }
              _scaffold.currentState?.closeDrawer();
              _controller.goToFraction(fraction);
            },
            onRemoveBookmark: (page) =>
                unawaited(_controller.removeBookmark(page)),
            onRemoveHighlight: (h) {
              if (_isPlaying(h)) unawaited(_voices.stop());
              unawaited(_controller.removeHighlight(h));
            },
            voicePlaying: _voices.playing,
            onPlayVoice: (h) => unawaited(_playVoice(h)),
          ),
          _ => null,
        },
        // Horizontal drags turn pages; the drawer opens from its button.
        drawerEnableOpenDragGesture: false,
        // The keys go back to the book when the drawer closes (on a TV
        // with the bars up, to its button).
        onDrawerChanged: (open) {
          if (!open) _refocus();
        },
        body: switch (session) {
          AsyncData(value: final session) => _reading(context, session),
          AsyncError(:final error) => _message(
            ErrorRetry(error: error, onRetry: () => ref.invalidate(provider)),
          ),
          _ => _message(const LoadingRing(size: 48, onMedia: true)),
        },
      ),
    );
  }

  Widget _message(Widget child) => Stack(
    children: [
      Center(child: child),
      SafeArea(
        child: IconButton(
          key: ReaderScreen.backButton,
          color: context.tokens.osdInk,
          icon: const Icon(Icons.arrow_back),
          onPressed: context.pop,
        ),
      ),
    ],
  );

  /// Page [index] at rest: the page on its paper; blank paper for none
  /// (the back of the book, facing its last page).
  Widget _sheet(
    ReaderSession session,
    int? index,
    PageColors colors, {
    bool left = false,
  }) => ColoredBox(
    color: colors.paper,
    child: index == null
        ? const SizedBox.expand()
        : Stack(
            fit: StackFit.expand,
            children: [
              switch (_pageShapes(session.document, index)) {
                final shapes? => LayoutBuilder(
                  builder: (context, box) {
                    final place = placePage(
                      box.biggest,
                      book: shapes.book,
                      own: shapes.own,
                    );
                    return Stack(
                      children: [
                        Positioned.fromRect(
                          rect: place.clip,
                          child: ClipRect(
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Positioned.fromRect(
                                  rect: place.page.shift(-place.clip.topLeft),
                                  key: ReaderScreen.picture,
                                  child: session.document.buildPage(
                                    index,
                                    colors,
                                    marks: _marks(session, index),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                null => Center(
                  child: session.document.buildPage(
                    index,
                    colors,
                    marks: _marks(session, index),
                  ),
                ),
              },
              if (session.isBookmarked(index))
                IgnorePointer(
                  key: ReaderScreen.ribbon,
                  child: CustomPaint(
                    painter: _RibbonPainter(
                      context.tokens.accent2,
                      left: _ribbonLeft(left: left),
                    ),
                  ),
                ),
            ],
          ),
  );

  /// The shapes page [index] is placed by on its sheet ([placePage]): the
  /// book's for pages like it (with two pages side by side, its single
  /// page's), and its own; null for a page of text, which is the sheet's.
  PageShapes? _pageShapes(BookDocument document, int index) {
    if (!document.pageHasOwnShape(index)) return null;
    final own = document.pageAspectRatio(index);
    final book = _spreads?.twoPages ?? false
        ? _bookShapes.singlePage ?? own
        : _bookShapes.of(own);
    return (book: book, own: own);
  }

  /// What a page's picture (for a turn, or the ruler's preview) draws: the
  /// highlights at rest, and the search's matches.
  List<PageMark> _imageMarks(ReaderSession session) => [
    ..._highlightMarks(session),
    ..._matchMarks(),
  ];

  /// Page [page] as [sheetImage] draws it here: the theme's colours, the
  /// marks, the ribbon of a bookmarked page.
  Future<ui.Image> _pageImage(
    ReaderSession session,
    int page,
    Size size,
    double ratio,
    PageColors colors, {
    bool left = false,
  }) => sheetImage(
    session,
    page,
    size,
    ratio,
    colors,
    _imageMarks(session),
    session.isBookmarked(page) ? context.tokens.accent2 : null,
    _ribbonLeft(left: left),
    _pageShapes(session.document, page),
  );

  /// Whether the ribbon of a page hangs near its left corner: the outer
  /// one, away from the spine. A book read from right to left is shown in
  /// a mirror, its pages each the right way round, so the page built as
  /// the right one is on the left, and the other way.
  bool _ribbonLeft({required bool left}) => left != _rightToLeft;

  final _left = GlobalKey();
  final _right = GlobalKey();
  final _stack = GlobalKey();

  /// The spread shown, as last built.
  Spreads? _spreads;
  int _spread = 0;
  ReaderSession? _shown;

  /// The page shown at rest that holds [page], if it is one.
  RenderBox? _pageBox(int page) {
    final spreads = _spreads;
    if (spreads == null) return null;
    final key = spreads.left(_spread) == page
        ? _left
        : spreads.right(_spread) == page
        ? _right
        : null;
    final box = key?.currentContext?.findRenderObject();
    return box is RenderBox && box.hasSize && !box.size.isEmpty ? box : null;
  }

  /// The page under [global], and where on it in its unit square. With
  /// [page]: that page, wherever the point is.
  (int, Offset)? _pagePoint(Offset global, {int? page}) {
    final spreads = _spreads;
    if (spreads == null) return null;
    for (final index in [spreads.left(_spread), spreads.right(_spread)]) {
      if (index == null || (page != null && index != page)) continue;
      final box = _pageBox(index);
      if (box == null) continue;
      final local = box.globalToLocal(global);
      if (page == null && !(Offset.zero & box.size).contains(local)) continue;
      return (
        index,
        Offset(local.dx / box.size.width, local.dy / box.size.height),
      );
    }
    return null;
  }

  /// A tap on a link in a page follows it. True when there was one.
  bool _followLink(Offset global) {
    final (page, at) = _pagePoint(global) ?? (null, Offset.zero);
    return page != null && _controller.followLink(at, page: page);
  }

  // --- Selecting and highlighting -------------------------------------------

  /// The text selected, in book characters, on page [_selectionPage];
  /// [_anchor] is where it began (a word on touch), [_selecting] while the
  /// pointer is still down.
  TextRange? _selection;
  TextRange? _anchor;
  int? _selectionPage;
  bool _selecting = false;

  /// The highlight tapped, whose menu is open (on [_selectionPage]).
  Highlight? _openHighlight;

  /// A pointer came down while the menu was open: it only closes it.
  bool _dismissing = false;

  void _clearSelection() {
    _selection = _anchor = _selectionPage = _openHighlight = null;
    _selecting = false;
  }

  /// What the menu is for, once the pointer is up.
  TextRange? get _menuRange =>
      _openHighlight?.range ?? (_selecting ? null : _selection);

  BookDocument? get _document => _shown?.document;

  bool _onText(Offset global) {
    final document = _document;
    if (document == null || !document.selectable) return false;
    final (page, at) = _pagePoint(global) ?? (null, Offset.zero);
    return page != null && document.offsetAt(page, at) != null;
  }

  /// Starts a selection at [global]: the word there ([word], touch), or
  /// the place between two letters (a mouse).
  void _startSelection(Offset global, {required bool word}) {
    final document = _document;
    final (page, at) = _pagePoint(global) ?? (null, Offset.zero);
    if (document == null || page == null) return;
    final TextRange? anchor;
    if (word) {
      anchor = document.wordAt(page, at);
    } else {
      final offset = document.offsetAt(page, at);
      anchor = offset == null ? null : TextRange.collapsed(offset);
    }
    if (anchor == null) return;
    setState(() {
      _clearSelection();
      _selectionPage = page;
      _anchor = _selection = anchor;
      _selecting = true;
    });
  }

  /// Takes the selection from where it began to [global] (on its page).
  void _extendSelection(Offset global) {
    final document = _document;
    final page = _selectionPage;
    final anchor = _anchor;
    if (document == null || page == null || anchor == null) return;
    final (_, at) = _pagePoint(global, page: page) ?? (null, Offset.zero);
    final offset = document.offsetAt(page, at, near: true);
    if (offset == null) return;
    final range = offset < anchor.start
        ? TextRange(start: offset, end: anchor.end)
        : TextRange(start: anchor.start, end: math.max(offset, anchor.end));
    if (range != _selection) setState(() => _selection = range);
  }

  bool _selectsOnDrag(PointerDownEvent event) =>
      event.kind == PointerDeviceKind.mouse && _onText(event.position);

  /// A mouse dragged over text selects it, from where it went down.
  void _setUpSelectDrag(FilteredPan drag) {
    drag
      ..allows = _selectsOnDrag
      // A mouse only: a touchpad's two fingers scroll (see [_onSwipe]).
      ..supportedDevices = const {PointerDeviceKind.mouse}
      ..dragStartBehavior = DragStartBehavior.down
      ..onStart = (d) {
        _startSelection(d.globalPosition, word: false);
      }
      ..onUpdate = (d) {
        _extendSelection(d.globalPosition);
      }
      ..onEnd = (_) {
        _endSelection();
      }
      ..onCancel = _endSelection;
  }

  /// A finger held on a word selects it; moved, it takes in more.
  void _setUpSelectPress(LongPressGestureRecognizer press) {
    press
      ..onLongPressStart = (d) {
        _startSelection(d.globalPosition, word: true);
      }
      ..onLongPressMoveUpdate = (d) {
        _extendSelection(d.globalPosition);
      }
      ..onLongPressEnd = (_) {
        _endSelection();
      };
  }

  void _endSelection() {
    if (!_selecting) return;
    setState(() {
      _selecting = false;
      if (_selection?.isCollapsed ?? true) _clearSelection();
    });
  }

  /// The highlight drawn under [global], the last one made on top.
  (int, Highlight)? _highlightAt(Offset global) {
    final session = _shown;
    final (page, at) = _pagePoint(global) ?? (null, Offset.zero);
    if (session == null || page == null || !session.document.selectable) {
      return null;
    }
    for (final h in session.highlights.reversed) {
      final rects = session.document.rectsOf(page, h.range);
      if (rects.any((r) => r.inflate(0.002).contains(at))) return (page, h);
    }
    return null;
  }

  /// What page [page] draws under its text: the highlights, and the
  /// selection (or the highlight whose menu is open).
  List<PageMark> _marks(ReaderSession session, int page) {
    final selected = _openHighlight?.range ?? _selection;
    return [
      ..._highlightMarks(session, playing: _isPlaying),
      ..._matchMarks(),
      if (selected != null && !selected.isCollapsed && _selectionPage == page)
        PageMark(
          selected.start,
          selected.end,
          Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
        ),
    ];
  }

  /// The highlights as marks; one with a voice note has its button,
  /// stop while [playing] says it plays (the pictures for a page turn show
  /// them all at rest: play).
  static List<PageMark> _highlightMarks(
    ReaderSession session, {
    bool Function(Highlight)? playing,
  }) => [
    for (final h in session.highlights)
      PageMark(
        h.start,
        h.end,
        h.color.fill,
        badge: !h.hasVoice
            ? null
            : (playing?.call(h) ?? false)
            ? PageBadge.stop
            : PageBadge.play,
      ),
  ];

  /// The voice note whose button is under [global], if any.
  Highlight? _voiceBadgeAt(Offset global) {
    final session = _shown;
    final (page, at) = _pagePoint(global) ?? (null, Offset.zero);
    if (session == null || page == null) return null;
    for (final h in session.highlights.reversed) {
      if (!h.hasVoice) continue;
      // A little larger than drawn: it is small, and a finger is not.
      final badge = session.document.badgeOf(page, h.range);
      if (badge != null && badge.inflate(0.012).contains(at)) return h;
    }
    return null;
  }

  Future<void> _color(HighlightColor color) async {
    final open = _openHighlight;
    final selection = _selection;
    setState(_clearSelection);
    _focus.requestFocus();
    if (open != null) {
      await _controller.updateHighlight(open, color: color);
    } else if (selection != null) {
      await _controller.highlight(selection, color);
    }
  }

  /// Writes the note of the highlight open, or of the selection (which
  /// then becomes a yellow highlight, once the note is saved).
  Future<void> _note() async {
    final open = _openHighlight;
    final selection = _selection;
    setState(_clearSelection);
    final note = await showDialog<String>(
      context: context,
      builder: (_) => _NoteDialog(initial: open?.note ?? ''),
    );
    _focus.requestFocus();
    if (note == null) return;
    var target = open;
    if (target == null && selection != null) {
      target = await _controller.highlight(selection, HighlightColor.yellow);
    }
    if (target != null) {
      await _controller.updateHighlight(target, note: note);
    }
  }

  Future<void> _copy() async {
    final range = _menuRange;
    final document = _document;
    setState(_clearSelection);
    _focus.requestFocus();
    if (range == null || document == null) return;
    await Clipboard.setData(ClipboardData(text: document.textOf(range)));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.l10n.textCopied)));
  }

  /// Opens the quote card of the selection, or of the highlight open.
  Future<void> _share(ReaderSession session) async {
    final range = _menuRange;
    final open = _openHighlight;
    setState(_clearSelection);
    if (range == null) return _focus.requestFocus();
    await showShareQuote(
      context,
      quote: session.document.textOf(range),
      item: session.item,
      // Notes are the plugin's: without it a highlight's would be stale.
      note: session.annotations ? open?.note ?? '' : '',
      color: open?.color ?? HighlightColor.yellow,
    );
    _focus.requestFocus();
  }

  Future<void> _remove() async {
    final open = _openHighlight;
    setState(_clearSelection);
    _focus.requestFocus();
    if (open == null) return;
    if (_isPlaying(open)) await _voices.stop();
    await _controller.removeHighlight(open);
  }

  // --- Voice notes ------------------------------------------------------------

  /// The longest voice note: past it, the recording ends and is kept.
  static const maxVoiceNote = Duration(minutes: 10);

  void _voiceChanged() {
    if (mounted) setState(() {});
  }

  bool _isPlaying(Highlight h) =>
      h.hasVoice && _voices.playing.value == h.voice;

  /// Plays [h]'s voice note, or stops it when it is the one playing.
  Future<void> _playVoice(Highlight h) async {
    if (_isPlaying(h)) return _voices.stop();
    await _voices.play(h.voice);
  }

  /// Records a voice note for the highlight open, or for the selection
  /// (which then becomes a yellow highlight, once the note is saved). The
  /// menu goes; a dialog shows the time until Save or Cancel.
  Future<void> _recordVoice() async {
    final open = _openHighlight;
    final selection = _selection;
    setState(_clearSelection);
    final recorder = ref.read(noteRecorderProvider);
    final String file;
    try {
      await _voices.stop();
      file = await recorder.start();
    } on Object catch (e) {
      log.warning('reader', 'no voice note', e);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(context.l10n.recordingFailed)));
      _focus.requestFocus();
      return;
    }
    if (!mounted) return unawaited(recorder.cancel());
    final save = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _RecordingDialog(limit: maxVoiceNote),
    );
    _focus.requestFocus();
    if (save != true) return recorder.cancel();
    final length = await recorder.stop();
    var target = open;
    if (target == null && selection != null) {
      target = await _controller.highlight(selection, HighlightColor.yellow);
    }
    if (target != null) {
      await _controller.attachVoice(target, file, length);
    }
  }

  /// Deletes the voice note of the highlight open; its menu stays.
  Future<void> _deleteVoice() async {
    final open = _openHighlight;
    if (open == null) return;
    if (_isPlaying(open)) await _voices.stop();
    setState(() => _openHighlight = open.copyWith(voice: ''));
    await _controller.removeVoice(open);
  }

  /// Where [range] is on page [page], in the stack's coordinates.
  Rect? _rectOf(BookDocument document, int page, TextRange range) {
    final box = _pageBox(page);
    final stack = _stack.currentContext?.findRenderObject();
    if (box == null || stack is! RenderBox) return null;
    final rects = document.rectsOf(page, range);
    if (rects.isEmpty) return null;
    final unit = rects.reduce((a, b) => a.expandToInclude(b));
    Offset place(Offset p) => stack.globalToLocal(
      box.localToGlobal(Offset(p.dx * box.size.width, p.dy * box.size.height)),
    );
    return Rect.fromPoints(place(unit.topLeft), place(unit.bottomRight));
  }

  /// The menu, over (or under) the text it is for.
  Widget? _menu(ReaderSession session) {
    final range = _menuRange;
    final page = _selectionPage;
    if (range == null || page == null) return null;
    final anchor = _rectOf(session.document, page, range);
    if (anchor == null) return null;
    final open = _openHighlight;
    return CustomSingleChildLayout(
      delegate: _MenuLayout(anchor),
      child: ValueListenableBuilder(
        valueListenable: _voices.playing,
        builder: (context, _, _) => HighlightMenu(
          color: open?.color,
          note: open?.note ?? '',
          onColor: (c) => unawaited(_color(c)),
          onNote: () => unawaited(_note()),
          onCopy: () => unawaited(_copy()),
          // Making and posting an image is not a thing done from a sofa.
          onShare: ref.watch(televisionProvider)
              ? null
              : () => unawaited(_share(session)),
          onRecord: ref.watch(microphoneProvider)
              ? () => unawaited(_recordVoice())
              : null,
          onRemove: open == null ? null : () => unawaited(_remove()),
          voiceLength: open != null && open.hasVoice ? open.voiceLength : null,
          voicePlaying: open != null && _isPlaying(open),
          onPlayVoice: open == null ? null : () => unawaited(_playVoice(open)),
          onDeleteVoice: () => unawaited(_deleteVoice()),
          annotations: session.annotations,
        ),
      ),
    );
  }

  Future<void> _showDisplaySettings(ReaderSession session) async {
    _setHints(false);
    _rememberOpener();
    await showModalBottomSheet<void>(
      context: context,
      // Taller than half the window: it scrolls past that.
      isScrollControlled: true,
      // The page stays as it is, to see each choice on it.
      barrierColor: Colors.transparent,
      // The bottom sheet only slides the panel in: the glass, and the drag
      // handle, are DisplaySheet's.
      backgroundColor: Colors.transparent,
      elevation: 0,
      constraints: BoxConstraints(
        maxWidth: DisplaySheet.maxWidth + 2 * context.tokens.space(4),
      ),
      builder: (_) => DisplaySheet(
        reflowable: session.document.reflowable,
        itemId: widget.itemId,
        bookRightToLeft: session.document.rightToLeft,
      ),
    );
    _refocus();
  }

  /// The sheet an EPUB is laid out for, in [room], on whole pixels at
  /// [ratio]: the pages at rest are laid out exactly as the pictures of a
  /// turn, which are whole pixels. A hair apart, the text of the pictures
  /// sat a pixel off the page's, and blinked as a turn began and ended.
  static Size _reflowSheet(Size room, double ratio) {
    final aspect = SheetShape.textAspect(room);
    final width = room.width / room.height > aspect
        ? room.height * aspect
        : room.width;
    double whole(double v) => (v * ratio).floorToDouble() / ratio;
    return Size(whole(width), whole(width / aspect));
  }

  /// Where an EPUB's text does not go on a sheet that is the whole screen,
  /// [width] wide: under the system's bars and the notch, and past
  /// [ReaderScreen.maxLineWidth]. The same on both sides, so the text stays
  /// in the middle.
  static EdgeInsets _keepClear(EdgeInsets system, double width) {
    final side = [
      system.left + ReaderScreen._clearance,
      system.right + ReaderScreen._clearance,
      (width - ReaderScreen.maxLineWidth) / 2,
    ].reduce(math.max);
    return EdgeInsets.fromLTRB(
      side,
      system.top + ReaderScreen._clearance,
      side,
      system.bottom + ReaderScreen._clearance,
    );
  }

  /// The sheet last asked for (an EPUB): its size, and where its text does
  /// not go. A rebuild asks only on a change.
  (Size, EdgeInsets)? _laidOutFor;

  /// The sheets of [_shapesOf]'s pages, worked out once per book and per
  /// layout (an EPUB's pictures of pages are known once it is cut), before
  /// its first page shows.
  BookShapes _bookShapes = BookShapes.none;
  (BookDocument, int, int)? _shapesOf;

  BookShapes _shapesFor(BookDocument document, int pageCount) {
    final key = (document, document.layoutVersion, pageCount);
    if (key != _shapesOf) {
      _shapesOf = key;
      _bookShapes = BookShapes.of([
        for (var page = 0; page < pageCount; page++)
          if (document.pageHasOwnShape(page)) document.pageAspectRatio(page),
      ]);
    }
    return _bookShapes;
  }

  Widget _reading(BuildContext context, ReaderSession session) {
    if (!_focusAsked) {
      _focusAsked = true;
      // On touch the book opens full screen, without the bars (a tap in the
      // middle brings them; on a TV the center). Only now that there is a
      // book: while it loads, or fails to, the system's bars stay.
      final fullScreen = _paged(context);
      _chromeVisible = !fullScreen;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _focus.requestFocus();
        if (fullScreen) _showChrome(false);
      });
    }
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: (_, event) => _onKey(session, event),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final document = session.document;
          final rightToLeft = _rightToLeft = _readsRightToLeft(session);
          final paged = _paged(context);
          // The page over the whole screen, the bars coming over it: always
          // on touch and a TV (its overscan kept clear as the system's
          // bars), in full screen with a mouse.
          final bleed = paged || _fullScreen;
          final system = paged ? _systemInsets(context) : EdgeInsets.zero;
          final around = bleed
              ? system + ReaderScreen.touchMargin
              : ReaderScreen.margin;
          final room = around.deflateSize(constraints.biggest);
          final small =
              WindowSize.of(context) == WindowSize.compact ||
              WindowSize.isShort(context);
          final shapes = _shapesFor(document, session.pageCount);
          // Whether two pages fit goes by the book's single page, not the
          // one shown: a double page on the way does not change the layout.
          final twoPages =
              session.pageCount > 0 &&
              showsTwoPages(
                _prefs.layout,
                room,
                document.reflowable
                    ? 0.72
                    : shapes.singlePage ??
                          document.pageAspectRatio(session.page),
                small: small,
              );
          final spreads = Spreads(session.pageCount, twoPages: twoPages);
          final spread = spreads.of(session.page);
          _spreads = spreads;
          _spread = spread;
          _shown = session;
          _zoomable = session.pageCount > 0 && !document.reflowable;
          // Another spread shows (the ruler, a key, the contents): the
          // zoom was the last one's.
          if (_isZoomed && spread != _zoomedSpread) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && _spread != _zoomedSpread) {
                _setZoom(PageZoom.none);
              }
            });
          }
          // Turned away from the selection: it is gone.
          if (_selectionPage case final p?
              when p != spreads.left(spread) && p != spreads.right(spread)) {
            _clearSelection();
          }
          // The space each page gets.
          final pageRoom = twoPages ? Size(room.width / 2, room.height) : room;
          // The page shown, with one page: when it has a shape of its own (a
          // PDF's or a comic's page, an EPUB's picture of a page), the
          // book's for pages like it, single or double ([BookShapes]), else
          // the sheet's (an EPUB's text). Two pages of an EPUB side by side
          // are both the sheet laid out for them.
          final shownPage = session.pageCount == 0
              ? null
              : spreads.right(spread) ?? spreads.left(spread)!;
          final ownShape =
              shownPage != null &&
              !(document.reflowable && twoPages) &&
              document.pageHasOwnShape(shownPage);
          final shape = SheetShape.of(
            screen: constraints.biggest,
            room: pageRoom,
            // Two pages side by side: an open book of single pages, a double
            // page fitted in its half, so the book never changes size.
            ownAspect: !ownShape
                ? null
                : twoPages
                ? shapes.singlePage ?? document.pageAspectRatio(shownPage)
                : shapes.of(document.pageAspectRatio(shownPage)),
            bleed: bleed,
            twoPages: twoPages,
            small: small,
          );
          final fills = shape.fills;
          final pageAspect = shape.aspect;
          final margin = fills ? EdgeInsets.zero : around;
          final ratio = MediaQuery.devicePixelRatioOf(context);
          // An EPUB's sheet on the desk: its pages of text exactly this size.
          Size? reflowSheet;
          if (document.reflowable) {
            // The sheet laid out stays as it is from page to page: a picture
            // of a page in its own shape is drawn to fit the one shown.
            final sheet = shape.textFills
                ? constraints.biggest
                : reflowSheet = _reflowSheet(pageRoom, ratio);
            final keepClear = shape.textFills
                ? _keepClear(system, sheet.width)
                : EdgeInsets.zero;
            // Pages are cut for the sheet once its size is known (after
            // this frame: state cannot change while building).
            if ((sheet, keepClear) != _laidOutFor && !sheet.isEmpty) {
              _laidOutFor = (sheet, keepClear);
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _controller.layout(sheet, keepClear: keepClear);
              });
            }
          }
          final colors = _theme.pageColors;
          final chapters = _chaptersOf(session);
          // The sheet that turns: the page, or with two pages the one on the
          // right, bound at the spine, turning over onto the left one.
          final curl = session.pageCount == 0
              // An EPUB being cut into its first pages: still opening.
              ? document.reflowable
                    ? const Center(child: LoadingRing(size: 48, onMedia: true))
                    : const SizedBox.shrink()
              : PageCurlView(
                  key: _curl,
                  pageCount: spreads.count,
                  page: spread,
                  paper: colors.paper,
                  // New colours or a new layout: new pictures too.
                  layoutVersion: Object.hash(
                    document.layoutVersion,
                    colors,
                    spreads,
                    Object.hashAll(session.highlights),
                    Object.hashAll(session.bookmarks),
                    _matches?.index,
                    _matches?.hits.length,
                  ),
                  // A mouse dragged over text selects it.
                  turnsOnDrag: (event) => !_selectsOnDrag(event),
                  // The paper's sound, unless turned off.
                  onDragMove: _sounds?.rub,
                  onDragEnd: _sounds?.stopRubbing,
                  onTurn: _sounds?.turn,
                  // A page about to show: decoded before it does.
                  onWarm: (index) {
                    for (final page in [
                      spreads.right(index),
                      spreads.left(index),
                    ]) {
                      if (page != null) {
                        unawaited(document.warmPage(page, context));
                      }
                    }
                  },
                  rightToLeft: rightToLeft,
                  onPastEnd: () => unawaited(_readNext()),
                  zoom: _zoomable ? _zoom : null,
                  // A zoomed page moves under the finger; two fingers zoom.
                  dragTurns: () => !_isZoomed && !_pinching,
                  sheetBuilder: (index) => KeyedSubtree(
                    key: index == spread ? ReaderScreen.pages : null,
                    child: KeyedSubtree(
                      key: index == spread ? _right : null,
                      child: _sheet(session, spreads.right(index), colors),
                    ),
                  ),
                  leftBuilder: !twoPages
                      ? null
                      : (index) => switch (spreads.left(index)) {
                          final page? when index == spread => KeyedSubtree(
                            key: _left,
                            child: KeyedSubtree(
                              key: ReaderScreen.leftPage,
                              child: _sheet(session, page, colors, left: true),
                            ),
                          ),
                          final page? => _sheet(
                            session,
                            page,
                            colors,
                            left: true,
                          ),
                          // The cover: its card beside it, on the desk.
                          null when index == 0 => OsdTheme(
                            child: CoverCard(
                              session: session,
                              chapters: chapters,
                              ink: context.tokens.osdInk,
                              onStart: _next,
                              onContents: _openContents,
                            ),
                          ),
                          null => const SizedBox.shrink(),
                        },
                  leftImage: !twoPages
                      ? null
                      : (index, size, ratio) async =>
                            switch (spreads.left(index)) {
                              final page? => _pageImage(
                                session,
                                page,
                                size,
                                ratio,
                                colors,
                                left: true,
                              ),
                              null => null,
                            },
                  sheetImage: (index, size, ratio) =>
                      switch (spreads.right(index)) {
                        final page? => _pageImage(
                          session,
                          page,
                          size,
                          ratio,
                          colors,
                        ),
                        null => blankSheetImage(size, ratio, colors.paper),
                      },
                  onTurned: (index) => _controller.goTo(
                    spreads.first(index),
                    through: spreads.last(index),
                  ),
                );
          // Text is selected with a mouse drag (a drag on the margin still
          // turns the page), or held and dragged on touch.
          final pages = !document.selectable
              ? curl
              : RawGestureDetector(
                  behavior: HitTestBehavior.translucent,
                  gestures: {
                    FilteredPan:
                        GestureRecognizerFactoryWithHandlers<FilteredPan>(
                          () => FilteredPan(debugOwner: this),
                          _setUpSelectDrag,
                        ),
                    LongPressGestureRecognizer:
                        GestureRecognizerFactoryWithHandlers<
                          LongPressGestureRecognizer
                        >(
                          () => LongPressGestureRecognizer(debugOwner: this),
                          _setUpSelectPress,
                        ),
                  },
                  child: curl,
                );
          final menu = _menu(session);
          final matches = _matches;
          final chromeShown = _chromeVisible || _hints;
          final animate = !MediaQuery.disableAnimationsOf(context);
          final stack = Stack(
            key: _stack,
            fit: StackFit.expand,
            children: [
              // Sees every touch without taking part in deciding what it is
              // (a tap, a page turn).
              MouseRegion(
                cursor: _zoomCursor,
                child: Listener(
                  onPointerSignal: _onPointerSignal,
                  onPointerPanZoomStart: _onPadStart,
                  onPointerPanZoomUpdate: _onSwipe,
                  onPointerPanZoomEnd: _onPadEnd,
                  onPointerDown: (event) {
                    _focus.requestFocus();
                    _setHints(false);
                    _dismissing = _menuRange != null;
                    if (_dismissing) setState(_clearSelection);
                    _zoomPointerDown(event);
                  },
                  onPointerMove: _zoomPointerMove,
                  onPointerUp: _zoomPointerUp,
                  onPointerCancel: _zoomPointerUp,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (details) {
                      if (_dismissing || _gestureZoomed) return;
                      // A voice note's button plays it (or stops it), with
                      // no menu.
                      if (_voiceBadgeAt(details.globalPosition)
                          case final highlight?) {
                        unawaited(_playVoice(highlight));
                        return;
                      }
                      if (document.reflowable &&
                          _followLink(details.globalPosition)) {
                        return;
                      }
                      if (_highlightAt(details.globalPosition) case (
                        final page,
                        final highlight,
                      )) {
                        setState(() {
                          _clearSelection();
                          _selectionPage = page;
                          _openHighlight = highlight;
                        });
                        return;
                      }
                      final x = details.localPosition.dx / constraints.maxWidth;
                      if (x < ReaderScreen.edge) {
                        _towardLeft();
                      } else if (x > 1 - ReaderScreen.edge) {
                        _towardRight();
                      } else if (_zoomable) {
                        _onCenterTap(details.globalPosition);
                      } else {
                        _showChrome(!_chromeVisible);
                      }
                    },
                    // The sheet: the whole screen (a page of another shape
                    // fits in it, its paper around); or the page's shape, as
                    // large as fits, on the desk; with two, side by side as an
                    // open book.
                    child: fills
                        ? pages
                        : Padding(
                            padding: margin,
                            child: Center(
                              // A picture of a page keeps its own shape.
                              child: reflowSheet != null && !ownShape
                                  ? SizedBox(
                                      width: twoPages
                                          ? reflowSheet.width * 2
                                          : reflowSheet.width,
                                      height: reflowSheet.height,
                                      child: pages,
                                    )
                                  : AspectRatio(
                                      aspectRatio: twoPages
                                          ? pageAspect * 2
                                          : pageAspect,
                                      child: pages,
                                    ),
                            ),
                          ),
                  ),
                ),
              ),
              // Under the islands: their keys show over its scrim.
              if (_hints) const Positioned.fill(child: ShortcutHints()),
              AnimatedOpacity(
                key: ReaderScreen.chrome,
                opacity: chromeShown ? 1 : 0,
                duration: !animate
                    ? Duration.zero
                    : Duration(milliseconds: chromeShown ? 200 : 400),
                child: IgnorePointer(
                  ignoring: !chromeShown,
                  // Hidden, nothing in them takes the focus: a remote's
                  // arrows stay with what shows.
                  child: Focus(
                    focusNode: _chromeFocus,
                    child: ExcludeFocus(
                      excluding: !chromeShown,
                      child: ReaderChrome(
                        session: session,
                        rightToLeft: rightToLeft,
                        chapters: chapters,
                        shown: session.pageCount == 0
                            ? null
                            : (spreads.first(spread), spreads.last(spread)),
                        onBack: () => unawaited(_close()),
                        onSeek: _controller.goTo,
                        onPrevious: _previous,
                        onNext: _next,
                        onContents: _openContents,
                        onBookmark: () =>
                            unawaited(_controller.toggleBookmark()),
                        onDisplay: () =>
                            unawaited(_showDisplaySettings(session)),
                        onSearch: document.searchable
                            ? () => unawaited(_search(session))
                            : null,
                        fullScreen: _fullScreen,
                        // A TV is always full screen.
                        onFullScreen: _remote ? null : _toggleFullScreen,
                        zoomed: _isZoomed,
                        onZoom: _zoomable ? _zoomButton : null,
                        rulerFocus: _rulerFocus,
                        onShortcuts: paged ? null : () => _setHints(!_hints),
                        hints: _hints,
                        matches: [
                          for (final hit
                              in matches?.hits ?? const <SearchHit>[])
                            hit.fraction,
                        ],
                        thumbnail: (page, size) =>
                            _pageImage(session, page, size, ratio, colors),
                        onBusy: _setBusy,
                      ),
                    ),
                  ),
                ),
              ),
              if (matches != null)
                Positioned(
                  left: 16,
                  right: 16,
                  top: _insets.top + ReaderScreen.margin.top - 8,
                  child: Center(
                    child: MatchNavigator(
                      query: matches.query,
                      index: matches.index,
                      count: matches.hits.length,
                      onPrevious: () => _stepMatch(-1),
                      onNext: () => _stepMatch(1),
                      onClose: _closeMatches,
                      onQuery: () => unawaited(_search(session)),
                    ),
                  ),
                ),
              if (session.pageCount > 0 &&
                  spreads.last(spread) >= session.pageCount - 1 &&
                  !_endHidden)
                if (_nextAsked case AsyncData(value: final next))
                  Positioned(
                    left: 16,
                    right: 16,
                    // Above the bottom bar, shown or not, as the way back
                    // from a link is.
                    bottom:
                        math.max(
                          margin.bottom,
                          _insets.bottom + ReaderScreen.margin.bottom,
                        ) +
                        8,
                    child: Align(
                      alignment: Alignment.bottomRight,
                      child: OsdTheme(
                        child: EndCard(
                          book: session.item,
                          next: next,
                          onReadNext: () => unawaited(_readNext()),
                          onClose: () => unawaited(_close()),
                          onHide: () {
                            setState(() => _endHidden = true);
                            _refocus();
                          },
                        ),
                      ),
                    ),
                  ),
              if (session.linkedFrom case final from?)
                Positioned(
                  left: 0,
                  right: 0,
                  // Above the bottom bar, shown or not (on touch it comes
                  // over the page: above the system's bars too).
                  bottom:
                      math.max(
                        margin.bottom,
                        _insets.bottom + ReaderScreen.margin.bottom,
                      ) +
                      8,
                  child: Center(
                    child: ActionChip(
                      key: ReaderScreen.linkBack,
                      avatar: const Icon(Icons.undo, size: 18),
                      label: Text(
                        context.l10n.backToPage(
                          session.document.pageAt(from) + 1,
                        ),
                      ),
                      onPressed: _controller.returnFromLink,
                    ),
                  ),
                ),
              ?menu,
            ],
          );
          // The mouse moved: in full screen, the islands come back.
          return paged
              ? stack
              : MouseRegion(onHover: _onMouseMove, child: stack);
        },
      ),
    );
  }
}

/// Blank paper as an image of [size] at [pixelRatio]: the back of the book,
/// turning over its last page.
Future<ui.Image> blankSheetImage(Size size, double pixelRatio, Color paper) {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawColor(paper, BlendMode.src);
  final picture = recorder.endRecording();
  return picture
      .toImage(
        (size.width * pixelRatio).round(),
        (size.height * pixelRatio).round(),
      )
      .whenComplete(picture.dispose);
}

/// Sheet [index] as one image, laid out exactly like [_ReaderScreenState]
/// lays it out at rest (paper, page fitted in the middle), so the switch
/// between the live page and the bending picture does not show.
Future<ui.Image> sheetImage(
  ReaderSession session,
  int index,
  Size size,
  double pixelRatio, [
  PageColors colors = PageColors.plain,
  List<PageMark> marks = const [],
  Color? ribbon,
  bool left = false,
  PageShapes? shapes,
]) async {
  // A picture of a page goes where the page at rest has it ([placePage]):
  // drawn for that size, trimmed to the book's page.
  final place = shapes == null
      ? null
      : placePage(size, book: shapes.book, own: shapes.own);
  final area = place?.page ?? Offset.zero & size;
  final page = await session.document.pageImage(
    index,
    Size(area.width * pixelRatio, area.height * pixelRatio),
    colors,
    marks: marks,
  );
  final natural = Size(page.width.toDouble(), page.height.toDouble());
  final fitted = applyBoxFit(BoxFit.contain, natural, area.size);
  final target = Alignment.center.inscribe(fitted.destination, area);

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..drawColor(colors.paper, BlendMode.src);
  // The ribbon, over the whole sheet, is not trimmed with the page.
  canvas.save();
  if (place != null) {
    final clip = place.clip;
    canvas.clipRect(
      Rect.fromLTRB(
        clip.left * pixelRatio,
        clip.top * pixelRatio,
        clip.right * pixelRatio,
        clip.bottom * pixelRatio,
      ),
    );
  }
  // In pixels: where the page goes on the sheet's image.
  final pixels = Rect.fromLTWH(
    target.left * pixelRatio,
    target.top * pixelRatio,
    target.width * pixelRatio,
    target.height * pixelRatio,
  );
  if ((pixels.width - natural.width).abs() <= 1 &&
      (pixels.height - natural.height).abs() <= 1) {
    // Drawn for this size already (a hair off by rounding): copied pixel
    // for pixel, on whole pixels. Scaled by that hair, an EPUB's text came
    // out lighter than on the page at rest, and blinked as a turn started.
    canvas.drawImage(
      page,
      Offset(
        (pixels.center.dx - natural.width / 2).roundToDouble(),
        (pixels.center.dy - natural.height / 2).roundToDouble(),
      ),
      Paint(),
    );
  } else {
    canvas.drawImageRect(
      page,
      Offset.zero & natural,
      pixels,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }
  canvas.restore();
  if (ribbon != null) {
    canvas.scale(pixelRatio);
    _RibbonPainter.paintRibbon(canvas, size, ribbon, left: left);
  }
  page.dispose();
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(
      (size.width * pixelRatio).round(),
      (size.height * pixelRatio).round(),
    );
  } finally {
    picture.dispose();
  }
}

/// The bookmark's ribbon, hanging from the top of a bookmarked page near
/// its outer corner (the left one on a left page): drawn the same on the
/// page at rest and on its picture, so it turns with the sheet.
class _RibbonPainter extends CustomPainter {
  const _RibbonPainter(this.color, {this.left = false});

  final Color color;
  final bool left;

  static void paintRibbon(
    Canvas canvas,
    Size size,
    Color color, {
    bool left = false,
  }) {
    final width = (size.width * 0.045).clamp(10.0, 22.0);
    final height = width * 2.4;
    final from = left ? width * 1.4 : size.width - width * 2.4;
    final path = Path()
      ..moveTo(from, 0)
      ..lineTo(from + width, 0)
      ..lineTo(from + width, height)
      ..lineTo(from + width / 2, height - width * 0.45)
      ..lineTo(from, height)
      ..close();
    canvas
      ..drawShadow(path, const Color(0xFF000000), 2, false)
      ..drawPath(path, Paint()..color = color);
  }

  @override
  void paint(Canvas canvas, Size size) =>
      paintRibbon(canvas, size, color, left: left);

  @override
  bool shouldRepaint(_RibbonPainter old) =>
      old.color != color || old.left != left;
}

/// Puts the highlight menu over [anchor] (the text it is for), or under it
/// when there is no room above, always inside the screen.
class _MenuLayout extends SingleChildLayoutDelegate {
  _MenuLayout(this.anchor);

  final Rect anchor;
  static const _gap = 8.0;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen().deflate(const EdgeInsets.all(_gap));

  @override
  Offset getPositionForChild(Size size, Size child) {
    final x = (anchor.center.dx - child.width / 2)
        .clamp(_gap, math.max(_gap, size.width - child.width - _gap))
        .toDouble();
    final above = anchor.top - child.height - _gap;
    final below = anchor.bottom + _gap;
    final y = above >= _gap
        ? above
        : below + child.height <= size.height - _gap
        ? below
        : (size.height - child.height) / 2;
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_MenuLayout old) => old.anchor != anchor;
}

/// Writes a highlight's note: the text on Save, null on Cancel.
class _NoteDialog extends StatefulWidget {
  const _NoteDialog({required this.initial});

  final String initial;

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.note),
      content: SizedBox(
        width: 400,
        child: TextField(
          key: ReaderScreen.noteField,
          controller: _text,
          autofocus: true,
          minLines: 3,
          maxLines: 8,
          decoration: InputDecoration(
            hintText: l10n.noteHint,
            border: const OutlineInputBorder(),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ).withFocusRing(context),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_text.text),
          child: Text(l10n.save),
        ).withFocusRing(context),
      ],
    );
  }
}

/// While a voice note records: the time so far, Cancel and Save. Pops true
/// to keep it; at [limit] it is kept on its own.
class _RecordingDialog extends StatefulWidget {
  const _RecordingDialog({required this.limit});

  final Duration limit;

  @override
  State<_RecordingDialog> createState() => _RecordingDialogState();
}

class _RecordingDialogState extends State<_RecordingDialog> {
  // Counted in ticks, not read from a clock: the same in tests.
  int _seconds = 0;
  late final Timer _tick = Timer.periodic(const Duration(seconds: 1), (_) {
    setState(() => _seconds++);
    if (_seconds >= widget.limit.inSeconds) Navigator.of(context).pop(true);
  });

  @override
  void initState() {
    super.initState();
    _tick; // Starts counting.
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.recording),
      content: Row(
        children: [
          Icon(Icons.mic, color: Theme.of(context).colorScheme.error),
          const SizedBox(width: 12),
          Text(
            clockText(Duration(seconds: _seconds)),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ).withFocusRing(context),
        FilledButton(
          key: ReaderScreen.saveRecordingButton,
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.save),
        ).withFocusRing(context),
      ],
    );
  }
}
