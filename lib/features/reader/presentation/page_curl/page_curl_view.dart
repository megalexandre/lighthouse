import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../page_zoom.dart';
import 'curl_geometry.dart';
import 'page_curl_painter.dart';

/// Renders sheet [index] (paper and page, as shown) as an image of [size]
/// logical pixels at [pixelRatio].
typedef SheetImageBuilder = Future<ui.Image> Function(
  int index,
  Size size,
  double pixelRatio,
);

/// Renders the left page of spread [index] like [SheetImageBuilder]; null
/// when there is none (beside the cover).
typedef LeftImageBuilder = Future<ui.Image?> Function(
  int index,
  Size size,
  double pixelRatio,
);

/// A book's pages that turn like paper, following the finger (as Google
/// Play Books does): drag on the right half to lift the page, on the left
/// half to bring the previous one back. Let go past the middle (or flick)
/// and it turns; otherwise it falls back. [turnNext] and [turnPrevious]
/// play the same turn for keys and taps.
///
/// At rest the page is the widget [sheetBuilder] builds (crisp, live);
/// while turning, images of the two sheets ([sheetImage]) are bent by a
/// shader (shaders/page_curl.frag).
///
/// Two pages ([leftBuilder] and [leftImage] given): an open book. Each
/// index is a spread; the sheet is its right page, bound at the spine in the
/// middle, and it turns over onto the left one: its back is the next
/// spread's left page. Dragging on the left page brings the previous one
/// back over.
///
/// [rightToLeft] (a manga): all of that in a mirror. The page lifts from
/// its left edge and turns to the right; with two pages the cover is alone
/// on the left and each spread's first page on the right. The pages
/// themselves read as they are: each is mirrored back.
class PageCurlView extends ConsumerStatefulWidget {
  const PageCurlView({
    super.key,
    required this.pageCount,
    required this.page,
    required this.sheetBuilder,
    required this.sheetImage,
    required this.onTurned,
    this.paper = const Color(0xFFFFFFFF),
    this.layoutVersion = 0,
    this.leftBuilder,
    this.leftImage,
    this.turnsOnDrag,
    this.onDragMove,
    this.onDragEnd,
    this.onTurn,
    this.onWarm,
    this.onPastEnd,
    this.rightToLeft = false,
    this.zoom,
    this.dragTurns,
  }) : assert(
         (leftBuilder == null) == (leftImage == null),
         'two pages need both the left page and its image',
       );

  final int pageCount;

  /// The page shown at rest (0-based).
  final int page;
  final Widget Function(int index) sheetBuilder;
  final SheetImageBuilder sheetImage;

  /// A turn finished: [page] is now the one to show.
  final ValueChanged<int> onTurned;
  final Color paper;

  /// Changes when the pages do (an EPUB laid out again): the pictures of
  /// the old ones are dropped, and a turn in progress ends where it is.
  final int layoutVersion;

  /// Two pages: the left page of spread [index] at rest.
  final Widget Function(int index)? leftBuilder;

  /// Two pages: the left page of spread [index] as an image.
  final LeftImageBuilder? leftImage;

  /// Whether a drag that starts with [event] turns the page; null: every
  /// one does. One that does not is left to the widgets around (a mouse
  /// selecting text).
  final bool Function(PointerDownEvent event)? turnsOnDrag;

  /// A dragged sheet moved, at a speed from 0 (barely) to 1 (fast), for
  /// the paper's sound; [onDragEnd] when the finger lets go.
  final ValueChanged<double>? onDragMove;
  final VoidCallback? onDragEnd;

  /// A turn begins that will finish on the next or previous page: a
  /// release past the middle (or a flick), a key, a tap, the wheel.
  final VoidCallback? onTurn;

  /// Sheet [index] may show soon (one ahead or behind): its live page can
  /// get ready, as its picture for the turn does.
  final ValueChanged<int>? onWarm;

  /// The last page was turned on, as any other would be (a key, a tap, a
  /// drag let go past the middle): there is no page after it, but the
  /// reader may go on to the next book.
  final VoidCallback? onPastEnd;

  /// Pages turn from right to left, as a manga's do.
  final bool rightToLeft;

  /// How far the page at rest is zoomed in (see [ZoomedView]); null: it
  /// never is. Pages turn only at rest: the reader lets go of the zoom
  /// before it turns one.
  final ValueListenable<PageZoom>? zoom;

  /// Whether a drag may turn the page now, asked as it begins; null: it
  /// may. Not while the page is zoomed in (the drag moves it), nor during a
  /// pinch.
  final bool Function()? dragTurns;

  @override
  PageCurlViewState createState() => PageCurlViewState();
}

/// A turn in progress: the sheet lifted, the page under it, where it was
/// grabbed and where that point is now.
class _Turn {
  _Turn({
    required this.forward,
    required this.from,
    required this.grab,
    required this.finger,
  }) : target = finger;

  /// Forward: the page lifts to show the next. Backward: the previous page
  /// comes back over this one.
  final bool forward;
  final int from;
  final Offset grab;

  /// Where the grabbed point is drawn.
  Offset finger;

  /// Where the pointer puts the grabbed point; [finger] glides after it.
  Offset target;

  int get sheet => forward ? from : from - 1;
  int get under => forward ? from + 1 : from;
  int get after => forward ? from + 1 : from - 1;

  Offset get flat => grab;
  Offset get turned => turnedFinger(grab);

  /// Where the finger must end for this turn to happen.
  Offset get completion => forward ? turned : flat;
}

class PageCurlViewState extends ConsumerState<PageCurlView>
    with TickerProviderStateMixin {
  late final AnimationController _settle = AnimationController(vsync: this)
    ..addListener(_onSettleTick)
    ..addStatusListener(_onSettleStatus);
  Animation<Offset>? _settleTo;
  bool _settleCompletes = false;

  _Turn? _turn;
  Offset? _dragStart;

  /// The drag under way turns nothing: it began when drags could not
  /// ([PageCurlView.dragTurns]), or was let go of ([cancelDrag]).
  bool _dragCancelled = false;

  /// A drag from the last page, which has nothing to lift: where it
  /// started and where it is (see [PageCurlView.onPastEnd]).
  Offset? _pastEndStart;
  Offset? _pastEndAt;

  /// The whole view: the page, or with two pages the spread.
  Size _size = Size.zero;

  bool get _twoPages => widget.leftBuilder != null;

  /// The sheet that turns: the page, or the spread's right half. Turns are
  /// worked out in its coordinates (the spine at x = 0).
  Size get _sheet => _twoPages ? Size(_size.width / 2, _size.height) : _size;

  /// Where a sheet let go ends up turned: past the middle of the page, or
  /// past the spine with two.
  double? get _turnsAt => _twoPages ? 0 : null;

  /// Sheet images for the current size, by page.
  final _images = <int, ui.Image>{};
  final _loading = <int>{};
  Size? _imagesSize;

  /// Two pages: the left pages' images, by spread; null where there is no
  /// left page (known: not loading).
  final _lefts = <int, ui.Image?>{};
  final _loadingLefts = <int>{};

  bool get _reduceMotion => MediaQuery.disableAnimationsOf(context);

  /// The page a finished turn went to, until [PageCurlView.page] says so
  /// too (the parent rebuilds a frame later): a turn started meanwhile
  /// (a key held down, a second tap mid-animation) goes on from it, not
  /// from the page before.
  int? _turnedTo;

  int get _page => _turnedTo ?? widget.page;

  @override
  void didUpdateWidget(PageCurlView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.layoutVersion != oldWidget.layoutVersion ||
        widget.rightToLeft != oldWidget.rightToLeft) {
      _settle.stop();
      _follow.stop();
      _settleTo = null;
      _turn = null;
      _dragStart = null;
      _turnedTo = null;
      // build follows: no setState here.
      _handoff.stop();
      _handoffSpread = null;
      _dropImages();
      _imagesSize = null;
      return;
    }
    if (widget.page != oldWidget.page || widget.page == _turnedTo) {
      _turnedTo = null;
    }
  }

  /// The curl's last shader, alive until the next frame's replaces it.
  final _shaderSlot = CurlShaderSlot();

  @override
  void dispose() {
    _handoff.dispose();
    _follow.dispose();
    _settle.dispose();
    _shaderSlot.dispose();
    _dropImages();
    super.dispose();
  }

  void _dropImages() {
    for (final image in [..._images.values, ..._lefts.values]) {
      image?.dispose();
    }
    _images.clear();
    _lefts.clear();
    _failed.clear();
    _warmed.clear();
  }

  // --- Images --------------------------------------------------------------

  /// Pictures being drawn at most at once. All at once, each one took
  /// longer, and the next page waited for those it would not need yet.
  static const _parallel = 2;
  int _inFlight = 0;

  /// Pictures that could not be drawn (index, left page?): not tried again
  /// until the pictures are dropped.
  final _failed = <(int, bool)>{};

  /// Sheets handed to [PageCurlView.onWarm] while they stay wanted.
  final _warmed = <int>{};

  /// The sheets to have ready, the most needed first: a turn's two, then
  /// around the page shown (or the one a turn is going to, as soon as it
  /// is known): the next, the previous, and one more ahead, as reading
  /// goes forward.
  List<int> _wantedSheets() {
    final turn = _turn;
    final going = turn != null && _settle.isAnimating && _settleCompletes
        ? turn.after
        : _page;
    return {
      if (turn != null) ...[turn.sheet, turn.under],
      for (final i in [going, going + 1, going - 1, going + 2])
        if (i >= 0 && i < widget.pageCount) i,
    }.toList();
  }

  /// Gets the sheets around [page] ready, so a turn starts without a wait,
  /// the most needed first; called again as each picture is done.
  void _prefetch() {
    if (_size.isEmpty) return;
    if (_imagesSize != _size) {
      _dropImages();
      _imagesSize = _size;
    }
    final order = _wantedSheets();
    final wanted = order.toSet();
    for (final index in _images.keys.toList()) {
      if (!wanted.contains(index)) _images.remove(index)?.dispose();
    }
    for (final index in _lefts.keys.toList()) {
      if (!wanted.contains(index)) _lefts.remove(index)?.dispose();
    }
    _warmed.removeWhere((index) => !wanted.contains(index));
    for (final index in order) {
      if (_warmed.add(index)) widget.onWarm?.call(index);
    }
    for (final index in order) {
      for (final left in [false, if (_twoPages) true]) {
        if (_inFlight >= _parallel) return;
        if (left) {
          _loadLeft(index);
        } else {
          _load(index);
        }
      }
    }
  }

  /// A picture is done (or dropped, or failed): the next one starts.
  void _loaded() {
    _inFlight--;
    if (mounted) _prefetch();
  }

  void _load(int index) {
    if (_images.containsKey(index) ||
        _loading.contains(index) ||
        _failed.contains((index, false))) {
      return;
    }
    _loading.add(index);
    _inFlight++;
    final size = _size;
    final version = widget.layoutVersion;
    final ratio = MediaQuery.devicePixelRatioOf(context);
    final mirror = widget.rightToLeft;
    unawaited(
      widget
          .sheetImage(index, _sheet, ratio)
          .then<ui.Image>((image) => mirror ? _flipped(image) : image)
          .then(
            (image) {
              _loading.remove(index);
              if (!mounted ||
                  _imagesSize != size ||
                  widget.layoutVersion != version ||
                  widget.rightToLeft != mirror) {
                image.dispose();
              } else {
                setState(() {
                  _images.remove(index)?.dispose();
                  _images[index] = image;
                });
              }
              _loaded();
            },
            onError: (Object _) {
              _loading.remove(index);
              if (_imagesSize == size) _failed.add((index, false));
              _loaded();
            },
          ),
    );
  }

  void _loadLeft(int index) {
    final leftImage = widget.leftImage;
    if (leftImage == null ||
        _lefts.containsKey(index) ||
        _loadingLefts.contains(index) ||
        _failed.contains((index, true))) {
      return;
    }
    _loadingLefts.add(index);
    _inFlight++;
    final size = _size;
    final version = widget.layoutVersion;
    final ratio = MediaQuery.devicePixelRatioOf(context);
    final mirror = widget.rightToLeft;
    unawaited(
      leftImage(index, _sheet, ratio)
          .then<ui.Image?>(
            (image) => mirror && image != null ? _flipped(image) : image,
          )
          .then(
            (image) {
              _loadingLefts.remove(index);
              if (!mounted ||
                  _imagesSize != size ||
                  widget.layoutVersion != version ||
                  widget.rightToLeft != mirror) {
                image?.dispose();
              } else {
                setState(() {
                  _lefts.remove(index)?.dispose();
                  _lefts[index] = image;
                });
              }
              _loaded();
            },
            onError: (Object _) {
              _loadingLefts.remove(index);
              if (_imagesSize == size) _failed.add((index, true));
              _loaded();
            },
          ),
    );
  }

  // --- Turns from a finger -------------------------------------------------

  void _onPanStart(DragStartDetails details) {
    _dragCancelled = !(widget.dragTurns?.call() ?? true);
    if (_dragCancelled) return;
    _finishNow();
    _stopHandoff();
    final start = details.localPosition;
    final forward = start.dx >= _size.width / 2;
    final from = _page;
    _pastEndStart = _pastEndAt = null;
    if (forward ? from >= widget.pageCount - 1 : from <= 0) {
      if (forward) _pastEndStart = _pastEndAt = start;
      return;
    }
    final grab = Offset(_sheet.width, start.dy.clamp(0, _sheet.height));
    _dragStart = start;
    setState(() {
      _turn = _Turn(
        forward: forward,
        from: from,
        grab: grab,
        finger: forward ? grab : turnedFinger(grab),
      );
    });
    _prefetch();
  }

  /// When the sheet last moved under the finger, to tell its speed.
  Duration? _lastMove;

  /// A sheet that crosses its own width in this time is "fast" (1).
  static const _fastCrossing = Duration(milliseconds: 300);

  void _onPanUpdate(DragUpdateDetails details) {
    if (_dragCancelled) return;
    if (_pastEndStart != null) _pastEndAt = details.localPosition;
    final turn = _turn;
    final start = _dragStart;
    if (turn == null || start == null || _settle.isAnimating) return;
    final moved = details.localPosition - start;
    final before = constrainToSpine(_sheet, turn.grab, turn.target);
    turn.target = turn.forward
        // The grabbed edge follows the finger's movement.
        ? turn.grab + sheetMove(moved)
        // Coming back from fully turned. Two pages: the sheet follows the
        // finger, which has the whole spread to cross. One page: the
        // sheet is the whole view, so one page width of finger travel
        // brings it all the way.
        : turnedFinger(turn.grab) + sheetMove(moved, across: _twoPages ? 1 : 2);
    _reportSpeed(
      (constrainToSpine(_sheet, turn.grab, turn.target) - before).distance,
      details.sourceTimeStamp,
    );
    if (_reduceMotion) {
      setState(() => turn.finger = turn.target);
    } else if (!_follow.isActive) {
      unawaited(_follow.start());
    }
  }

  /// Moves the drawn sheet toward the pointer, a frame at a time, until it
  /// is there.
  late final Ticker _follow = createTicker(_onFollowTick);
  Duration _followLast = Duration.zero;

  void _onFollowTick(Duration elapsed) {
    final turn = _turn;
    if (turn == null || _settle.isAnimating) {
      _follow.stop();
      return;
    }
    // The first tick comes a frame after the move: it counts as one.
    final seconds = elapsed == Duration.zero
        ? 1 / 60
        : (elapsed - _followLast).inMicroseconds / 1e6;
    _followLast = elapsed;
    if ((turn.target - turn.finger).distance < 0.25) {
      setState(() => turn.finger = turn.target);
      _follow.stop();
      return;
    }
    setState(() => turn.finger = followStep(turn.finger, turn.target, seconds));
  }

  /// How fast the sheet itself moved [distance] px (held at the spine, it
  /// does not, however the finger goes), as 0 to 1.
  void _reportSpeed(double distance, Duration? at) {
    final report = widget.onDragMove;
    if (report == null || _sheet.width == 0) return;
    final last = _lastMove;
    _lastMove = at;
    // A frame's worth when the events carry no time.
    final seconds = at == null || last == null || at <= last
        ? 1 / 60
        : (at - last).inMicroseconds / 1e6;
    final perSecond = distance / seconds;
    final fast = _sheet.width / (_fastCrossing.inMicroseconds / 1e6);
    if (distance > 0.5) report((perSecond / fast).clamp(0.0, 1.0));
  }

  void _onPanEnd(DragEndDetails details) {
    if (_dragCancelled) {
      _dragCancelled = false;
      return;
    }
    final turn = _turn;
    _dragStart = null;
    _lastMove = null;
    widget.onDragEnd?.call();
    if ((_pastEndStart, _pastEndAt) case (final start?, final at?)) {
      _pastEndStart = _pastEndAt = null;
      // Let go where a sheet grabbed at its edge would have turned.
      final pointer = Offset(_sheet.width + (at - start).dx, 0);
      final v = details.velocity.pixelsPerSecond;
      if (shouldTurn(_sheet, pointer, v, at: _turnsAt)) {
        widget.onPastEnd?.call();
      }
    }
    if (turn == null) return;
    final v = details.velocity.pixelsPerSecond;
    // Where the sheet ends: over on the far side, or back where it lies (a
    // flick right, or let go short of the middle, brings a page back). Where
    // the pointer is decides, not the sheet a little behind it.
    final pointer = constrainToSpine(_sheet, turn.grab, turn.target);
    final over = shouldTurn(_sheet, pointer, v, at: _turnsAt);
    final turns = turn.forward ? over : !over;
    if (turns) widget.onTurn?.call();
    final target = turns
        ? turn.completion
        : (turn.forward ? turn.flat : turn.turned);
    _animateTo(
      target,
      completes: turns,
      duration: settleDuration(
        _sheet,
        constrainToSpine(_sheet, turn.grab, turn.finger),
        target,
      ),
      curve: Curves.easeOutCubic,
    );
  }

  /// Lets go of the page being dragged, which falls back where it lay: a
  /// second finger came down, for a pinch, not a turn. The rest of the
  /// drag moves nothing.
  void cancelDrag() {
    _dragCancelled = true;
    _pastEndStart = _pastEndAt = null;
    final turn = _turn;
    if (_dragStart == null) return;
    _dragStart = null;
    _lastMove = null;
    widget.onDragEnd?.call();
    if (turn == null || _settle.isAnimating) return;
    final target = turn.forward ? turn.flat : turn.turned;
    _animateTo(
      target,
      completes: false,
      duration: settleDuration(
        _sheet,
        constrainToSpine(_sheet, turn.grab, turn.finger),
        target,
      ),
      curve: Curves.easeOutCubic,
    );
  }

  final _viewKey = GlobalKey();

  /// The view's size: the page, or with two pages the spread.
  Size get viewSize => _size;

  /// Where [global] is in the view (its top left at 0, 0, as the reader
  /// sees it, unmirrored); null before it is laid out.
  Offset? toView(Offset global) {
    final box = _viewKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    return box.globalToLocal(global);
  }

  // --- Turns from keys and taps --------------------------------------------

  /// Turns to the next page, as a hand would from the bottom corner.
  void turnNext() => _autoTurn(forward: true);

  /// Brings the previous page back.
  void turnPrevious() => _autoTurn(forward: false);

  void _autoTurn({required bool forward}) {
    _finishNow();
    _stopHandoff();
    final from = _page;
    if (forward && from >= widget.pageCount - 1) {
      widget.onPastEnd?.call();
      return;
    }
    if (!forward && from <= 0) return;
    widget.onTurn?.call();
    if (_reduceMotion || _size.isEmpty) {
      _turned(forward ? from + 1 : from - 1);
      _startHandoff(_page);
      return;
    }
    final grab = autoGrab(_sheet);
    final turn = _Turn(
      forward: forward,
      from: from,
      grab: grab,
      finger: forward ? grab : turnedFinger(grab),
    );
    setState(() => _turn = turn);
    _prefetch();
    _animateTo(
      turn.completion,
      completes: true,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeInOutCubic,
    );
  }

  // --- Settling ------------------------------------------------------------

  void _animateTo(
    Offset target, {
    required bool completes,
    required Duration duration,
    required Curve curve,
  }) {
    final turn = _turn!;
    _follow.stop();
    _settleCompletes = completes;
    _settleTo = Tween(
      begin: constrainToSpine(_sheet, turn.grab, turn.finger),
      end: target,
    ).animate(CurvedAnimation(parent: _settle, curve: curve));
    _settle
      ..duration = duration
      ..forward(from: 0);
    // Where it is going is known now: the pages after it start loading
    // while it turns, not once it lands.
    if (completes) _prefetch();
  }

  void _onSettleTick() {
    final turn = _turn;
    final to = _settleTo;
    if (turn == null || to == null) return;
    setState(() => turn.finger = to.value);
  }

  void _onSettleStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) _end();
  }

  /// Ends a turn: the page changes if it was turning to the other side.
  void _end() {
    final turn = _turn;
    if (turn == null) return;
    final completes = _settleCompletes;
    _settleTo = null;
    setState(() => _turn = null);
    if (completes) _turned(turn.after);
    _startHandoff(_page);
  }

  void _turned(int page) {
    _turnedTo = page;
    widget.onTurned(page);
  }

  /// A new turn while one settles: the old one ends where it was going.
  void _finishNow() {
    if (_settle.isAnimating) {
      _settle.stop();
      _end();
    }
  }

  /// 1 while the sheet is up, fading to 0 as it lands on either side.
  double _shadowFor(_Turn turn) {
    final f = constrainToSpine(_sheet, turn.grab, turn.finger);
    final rest = [
      (f - turn.flat).distance,
      (f - turn.turned).distance,
    ].reduce((a, b) => a < b ? a : b);
    return (rest / (_sheet.width * 0.5)).clamp(0.0, 1.0);
  }

  // --- Drawing -------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final program = ref.watch(pageCurlProgramProvider).value;
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = _whole(constraints.biggest, ratio);
        if (size != _size) {
          _size = size;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _prefetch();
          });
        }
        final detector = RawGestureDetector(
          behavior: HitTestBehavior.translucent,
          gestures: {
            FilteredPan: GestureRecognizerFactoryWithHandlers<FilteredPan>(
              () => FilteredPan(debugOwner: this),
              (drag) => drag
                ..allows = widget.turnsOnDrag
                // Not a touchpad's two fingers: they scroll, and would drag
                // the sheet about (the reader turns a page for a swipe).
                ..supportedDevices = fingersAndMice
                ..onStart = _onPanStart
                ..onUpdate = _onPanUpdate
                ..onEnd = _onPanEnd
                ..onCancel = () {
                  if (_turn != null && !_settle.isAnimating) {
                    _onPanEnd(DragEndDetails());
                  }
                },
            ),
          },
          child: _sheets(program, size),
        );
        // Mirrored as a whole, the drags too: hit tests go through the
        // flip, so a drag from the left edge lifts the sheet.
        final view = widget.rightToLeft
            ? Transform.flip(flipX: true, child: detector)
            : detector;
        // Zoomed outside the mirror: the zoom is where the reader sees it.
        final zoom = widget.zoom;
        final zoomed = zoom == null
            ? view
            : ValueListenableBuilder<PageZoom>(
                valueListenable: zoom,
                builder: (context, zoom, view) =>
                    ZoomedView(zoom: zoom, child: view!),
                child: view,
              );
        return Center(
          child: SizedBox.fromSize(
            key: _viewKey,
            size: size,
            child: _OnWholePixels(ratio: ratio, child: zoomed),
          ),
        );
      },
    );
  }

  /// [room] cut to whole pixels, and with two pages to an even number of
  /// them across, so each page is whole pixels too: the pictures of a turn
  /// are, and on a page a pixel off them, the text in them came out
  /// thinner than on the page at rest (a blink as a turn began and ended).
  Size _whole(Size room, double ratio) {
    if (!room.isFinite || ratio <= 0) return room;
    var across = (room.width * ratio).floorToDouble();
    if (_twoPages && across.toInt().isOdd) across -= 1;
    return Size(across / ratio, (room.height * ratio).floorToDouble() / ratio);
  }

  /// [page] as the reader sees it: mirrored back inside the mirrored view.
  Widget _live(Widget page) =>
      widget.rightToLeft ? Transform.flip(flipX: true, child: page) : page;

  /// The pictures are drawn into the mirrored view as they are: each one
  /// is mirrored first, so it shows the right way round.
  static Future<ui.Image> _flipped(ui.Image image) async {
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..translate(image.width.toDouble(), 0)
      ..scale(-1, 1)
      ..drawImage(image, Offset.zero, Paint());
    final picture = recorder.endRecording();
    try {
      return await picture.toImage(image.width, image.height);
    } finally {
      picture.dispose();
      image.dispose();
    }
  }

  // --- Hand-off --------------------------------------------------------------

  /// How long the picture stays over the live page after a turn, then how
  /// long it takes to fade: one animation, so the hand-off settles.
  static const _handoffHoldTime = Duration(milliseconds: 250);
  static const _handoffFadeTime = Duration(milliseconds: 150);

  late final AnimationController _handoff =
      AnimationController(
        vsync: this,
        duration: _handoffHoldTime + _handoffFadeTime,
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed) _stopHandoff();
      });
  late final Animation<double> _handoffOpacity = Tween(begin: 1.0, end: 0.0)
      .animate(
        CurvedAnimation(
          parent: _handoff,
          curve: Interval(
            _handoffHoldTime.inMilliseconds /
                (_handoffHoldTime + _handoffFadeTime).inMilliseconds,
            1,
          ),
        ),
      );

  /// The spread whose picture lies over its live page, after a turn.
  int? _handoffSpread;

  /// A turn ended on spread [index]: its live page is built anew, and in a
  /// browser a PDF page is blank and a comic's empty for a few frames
  /// while they draw, as is an EPUB's picture still being decoded (a flash
  /// at the end of the turn). The picture the turn was drawn with is the
  /// same page, pixel for pixel (see [_OnWholePixels]), so it stays over it
  /// a moment and fades: nothing shows the switch.
  void _startHandoff(int index) {
    setState(() => _handoffSpread = index);
    unawaited(_handoff.forward(from: 0));
  }

  void _stopHandoff() {
    if (_handoffSpread == null) return;
    _handoff.stop();
    if (mounted) setState(() => _handoffSpread = null);
  }

  /// Spread [index]'s picture, fading, while it is handed off; null when it
  /// is not, or its pictures are not ready. RawImage holds its own handle:
  /// the picture may be dropped from [_images] meanwhile.
  Widget? _handoffPicture(int index) {
    final right = _images[index];
    if (_handoffSpread != index || right == null) return null;
    // Drawn for the sheet before it changed shape (off a page of its own
    // shape, a cover): stretched, it showed the page askew. Nor one drawn
    // for the new shape later: the live page shows by then.
    if (_imagesSize != _size) {
      _handoffSpread = null;
      return null;
    }
    if (_twoPages && !_lefts.containsKey(index)) return null;
    Widget picture = RawImage(image: right, fit: BoxFit.fill);
    if (_twoPages) {
      final left = _lefts[index];
      picture = Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: left == null
                ? const SizedBox.shrink()
                : RawImage(image: left, fit: BoxFit.fill),
          ),
          Expanded(child: picture),
        ],
      );
    }
    return Positioned.fill(
      child: IgnorePointer(
        child: FadeTransition(opacity: _handoffOpacity, child: picture),
      ),
    );
  }

  /// Spread [index] at rest: its page, or its two side by side.
  Widget _atRest(int index) {
    final left = widget.leftBuilder;
    if (left == null) return _live(widget.sheetBuilder(index));
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: _live(left(index))),
        Expanded(child: _live(widget.sheetBuilder(index))),
      ],
    );
  }

  Widget _sheets(ui.FragmentProgram? program, Size size) {
    final turn = _turn;
    if (turn == null) {
      _schedulePrefetch();
      // Always this Stack, the page its first child, picture or not: the
      // live page must not be built anew when the picture goes.
      return Stack(
        fit: StackFit.passthrough,
        children: [
          _atRest(_page),
          _handoffPicture(_page) ?? const SizedBox.shrink(),
        ],
      );
    }
    final curl = curlFor(_sheet, turn.grab, turn.finger);
    if (curl == null) return _atRest(turn.sheet);
    // A turn back with two pages is drawn mirrored (see _spreadPainter):
    // still lying where it was, the spread the turn started from.
    if (_twoPages &&
        !turn.forward &&
        curlFor(_sheet, turn.grab, _mirror(turn.finger)) == null) {
      return _atRest(turn.under);
    }
    if (program != null) {
      final painter = _twoPages
          ? _spreadPainter(program, turn)
          : switch ((_images[turn.sheet], _images[turn.under])) {
              (final ui.Image front, final ui.Image under) => PageCurlPainter(
                program: program,
                front: front,
                under: under,
                curl: curl,
                shadow: _shadowFor(turn),
                paper: widget.paper,
                slot: _shaderSlot,
              ),
              _ => null,
            };
      if (painter != null) return CustomPaint(size: size, painter: painter);
    }
    // No shader, or the images are not ready yet: a flat fold, the page
    // beneath showing past the fold line.
    final fold = Stack(
      fit: StackFit.expand,
      children: [
        _live(widget.sheetBuilder(turn.under)),
        ClipPath(
          clipper: _FlatPartClipper(curl),
          child: _live(widget.sheetBuilder(turn.sheet)),
        ),
      ],
    );
    final left = widget.leftBuilder;
    if (left == null) return fold;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: _live(left(turn.sheet))),
        Expanded(child: fold),
      ],
    );
  }

  /// The curl of an open book, or null while its pictures load. Forward:
  /// the right page lifts and lands on the left. Back: the left page peels
  /// off from its outer edge and lands on the right, the forward turn in a
  /// mirror. (Drawn instead as the sheet lifting from where it lies fully
  /// turned, a finger a little off its line tilted the whole sheet about
  /// the far end of the spine.)
  PageCurlPainter? _spreadPainter(ui.FragmentProgram program, _Turn turn) {
    // Each left page loaded, though maybe none (beside the cover).
    if (!_lefts.containsKey(turn.sheet) || !_lefts.containsKey(turn.under)) {
      return null;
    }
    final sheetFront = _images[turn.sheet];
    final underRight = _images[turn.under];
    final sheetBack = _lefts[turn.under];
    final leftBeneath = _lefts[turn.sheet];
    if (sheetFront == null || underRight == null || sheetBack == null) {
      return null;
    }
    if (turn.forward) {
      final curl = curlFor(_sheet, turn.grab, turn.finger);
      if (curl == null) return null;
      return PageCurlPainter(
        program: program,
        front: sheetFront,
        under: underRight,
        curl: curl,
        shadow: _shadowFor(turn),
        paper: widget.paper,
        back: sheetBack,
        underLeft: leftBeneath,
        slot: _shaderSlot,
      );
    }
    final curl = curlFor(_sheet, turn.grab, _mirror(turn.finger));
    if (curl == null) return null;
    return PageCurlPainter(
      program: program,
      front: sheetBack,
      under: leftBeneath,
      curl: curl,
      shadow: _shadowFor(turn),
      paper: widget.paper,
      back: sheetFront,
      underLeft: underRight,
      slot: _shaderSlot,
      mirrored: true,
    );
  }

  /// [finger] seen in a mirror over the spine.
  static Offset _mirror(Offset finger) => Offset(-finger.dx, finger.dy);

  bool _prefetchScheduled = false;

  void _schedulePrefetch() {
    if (_prefetchScheduled) return;
    _prefetchScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _prefetchScheduled = false;
      if (mounted) _prefetch();
    });
  }
}

/// What can drag a page: everything but a touchpad's scrolling fingers.
const fingersAndMice = {
  PointerDeviceKind.touch,
  PointerDeviceKind.mouse,
  PointerDeviceKind.stylus,
  PointerDeviceKind.invertedStylus,
  PointerDeviceKind.unknown,
};

/// A pan that only takes the pointers [allows] lets it (all, when null).
class FilteredPan extends PanGestureRecognizer {
  FilteredPan({super.debugOwner});

  bool Function(PointerDownEvent event)? allows;

  @override
  bool isPointerAllowed(PointerEvent event) =>
      (event is! PointerDownEvent || (allows?.call(event) ?? true)) &&
      super.isPointerAllowed(event);
}

/// The part of the sheet still lying flat: the page's rectangle cut by
/// the fold line (the lifted side removed).
class _FlatPartClipper extends CustomClipper<Path> {
  _FlatPartClipper(this.curl);

  final CurlGeometry curl;

  @override
  Path getClip(Size size) {
    final corners = [
      Offset.zero,
      Offset(size.width, 0),
      Offset(size.width, size.height),
      Offset(0, size.height),
    ];
    double side(Offset p) =>
        (p - curl.point).dx * curl.direction.dx +
        (p - curl.point).dy * curl.direction.dy;
    final kept = <Offset>[];
    for (var i = 0; i < corners.length; i++) {
      final a = corners[i];
      final b = corners[(i + 1) % corners.length];
      final (da, db) = (side(a), side(b));
      if (da <= 0) kept.add(a);
      if ((da < 0) != (db < 0)) kept.add(a + (b - a) * (da / (da - db)));
    }
    final path = Path();
    if (kept.isNotEmpty) path.addPolygon(kept, true);
    return path;
  }

  @override
  bool shouldReclip(_FlatPartClipper old) => old.curl != curl;
}

/// Paints its child on whole pixels of the screen: pages laid out at a
/// fraction of one (centred in an odd space) showed the pictures of a turn
/// a part of a pixel off the text, which thinned it.
class _OnWholePixels extends SingleChildRenderObjectWidget {
  const _OnWholePixels({required this.ratio, required super.child});

  final double ratio;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderOnWholePixels(ratio);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderOnWholePixels renderObject,
  ) => renderObject.ratio = ratio;
}

class _RenderOnWholePixels extends RenderProxyBox {
  _RenderOnWholePixels(this._ratio);

  double _ratio;

  set ratio(double value) {
    if (value == _ratio) return;
    _ratio = value;
    markNeedsPaint();
  }

  /// How far the child is moved, as last painted.
  Offset _shift = Offset.zero;

  @override
  void paint(PaintingContext context, Offset offset) {
    final at = localToGlobal(Offset.zero);
    double whole(double v) => (v * _ratio).roundToDouble() / _ratio;
    _shift = Offset(whole(at.dx) - at.dx, whole(at.dy) - at.dy);
    super.paint(context, offset + _shift);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintOffset(
        offset: _shift,
        position: position,
        hitTest: (result, position) =>
            super.hitTestChildren(result, position: position),
      );

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.translateByDouble(_shift.dx, _shift.dy, 0, 1);
}
