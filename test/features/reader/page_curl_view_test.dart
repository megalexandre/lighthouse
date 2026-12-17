import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/page_curl/curl_geometry.dart';
import 'package:lighthouse/features/reader/presentation/page_curl/page_curl_painter.dart';
import 'package:lighthouse/features/reader/presentation/page_curl/page_curl_view.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late ui.FragmentProgram program;

  setUpAll(() async {
    program = await ui.FragmentProgram.fromAsset('shaders/page_curl.frag');
  });

  late List<int> turned;

  /// Times the last page was turned on.
  var pastEnd = 0;
  late GlobalKey<PageCurlViewState> key;

  /// A blank sheet image of [size].
  ui.Image blank(Size size) {
    final r = ui.PictureRecorder();
    Canvas(r).drawColor(const Color(0xFFFFFFFF), BlendMode.src);
    return r.endRecording().toImageSync(
      size.width.round(),
      size.height.round(),
    );
  }

  /// A sheet that shows which way it faces: a bar at its top left, short
  /// lines from the left, [number] dots at its foot.
  ui.Image marked(Size size, int number) {
    final r = ui.PictureRecorder();
    final canvas = Canvas(r)..drawColor(const Color(0xFFFFFFFF), BlendMode.src);
    final ink = Paint()..color = const Color(0xFF333333);
    canvas.drawRect(
      Rect.fromLTWH(24, 28, size.width * 0.5, 16),
      Paint()..color = const Color(0xFFAA5CC3),
    );
    for (var i = 0; i < 20; i++) {
      final width = size.width * (i % 3 == 2 ? 0.4 : 0.8);
      canvas.drawRect(Rect.fromLTWH(24, 70 + i * 22.0, width, 6), ink);
    }
    for (var i = 0; i <= number; i++) {
      canvas.drawCircle(Offset(30.0 + i * 12, size.height - 30), 4, ink);
    }
    return r.endRecording().toImageSync(
      size.width.round(),
      size.height.round(),
    );
  }

  /// The view, 400 × 600; with [twoPages] a spread twice as wide, each
  /// spread but the first (the cover) with a left page. [pictures]: sheet
  /// images that show which way they face, else blank. [widthOf]: the
  /// view's width on each page, for pages of their own shape.
  Future<void> pump(
    WidgetTester tester, {
    int page = 1,
    bool reduceMotion = false,
    bool twoPages = false,
    bool rightToLeft = false,
    bool pictures = false,
    double Function(int page)? widthOf,
    Offset at = Offset.zero,
    bool Function()? dragTurns,
  }) async {
    turned = [];
    pastEnd = 0;
    key = GlobalKey();
    var current = page;
    final width = twoPages ? 800.0 : 400.0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pageCurlProgramProvider.overrideWithValue(AsyncData(program)),
        ],
        child: MediaQuery(
          data: MediaQueryData(
            size: Size(width, 600),
            disableAnimations: reduceMotion,
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            // The test surface is wider: the view gets width × 600.
            child: Padding(
              padding: EdgeInsets.only(left: at.dx, top: at.dy),
              child: Align(
                alignment: Alignment.topLeft,
                child: StatefulBuilder(
                  builder: (context, setState) => SizedBox(
                    width: widthOf?.call(current) ?? width,
                    height: 600,
                    child: PageCurlView(
                      key: key,
                      pageCount: 5,
                      page: current,
                      sheetBuilder: (i) => ColoredBox(
                        color: const Color(0xFFFFFFFF),
                        child: Center(child: Text('Sheet $i')),
                      ),
                      rightToLeft: rightToLeft,
                      sheetImage: (i, size, ratio) async =>
                          pictures ? marked(size, i) : blank(size),
                      leftBuilder: !twoPages
                          ? null
                          : (i) => i == 0
                                ? const SizedBox.shrink()
                                : Center(child: Text('Left $i')),
                      leftImage: !twoPages
                          ? null
                          : (i, size, ratio) async =>
                                i == 0 ? null : blank(size),
                      onTurned: (p) => setState(() {
                        turned.add(p);
                        current = p;
                      }),
                      onPastEnd: () => pastEnd++,
                      dragTurns: dragTurns,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder curlPainter() => find.byWidgetPredicate(
    (w) => w is CustomPaint && w.painter is PageCurlPainter,
  );

  testWidgets('the sheet follows the finger, bent by the shader', (
    tester,
  ) async {
    await pump(tester);
    final gesture = await tester.startGesture(const Offset(380, 300));
    await gesture.moveBy(const Offset(-40, 0));
    await gesture.moveBy(const Offset(-80, -10));
    await tester.pump();
    expect(curlPainter(), findsOneWidget);
    final painter =
        tester.widget<CustomPaint>(curlPainter()).painter! as PageCurlPainter;
    expect(painter.curl.radius, greaterThan(0));
    expect(painter.shadow, greaterThan(0));
    await gesture.up();
    await tester.pumpAndSettle();
  });

  PageCurlPainter painter(WidgetTester tester) =>
      tester.widget<CustomPaint>(curlPainter()).painter! as PageCurlPainter;

  testWidgets('a quick move: the sheet glides after the finger', (
    tester,
  ) async {
    await pump(tester);
    final gesture = await tester.startGesture(const Offset(380, 300));
    await gesture.moveBy(const Offset(-40, 0));
    await gesture.moveBy(const Offset(-160, 0));
    await tester.pump();
    final first = painter(tester).curl.point.dx;
    await tester.pump(const Duration(milliseconds: 16));
    final second = painter(tester).curl.point.dx;
    await tester.pumpAndSettle();
    final last = painter(tester).curl.point.dx;
    expect(first, greaterThan(second));
    expect(second, greaterThan(last));
    // At rest under the finger: as far as a curl straight to it.
    final reached = curlFor(
      const Size(400, 600),
      const Offset(400, 300),
      const Offset(200, 300),
    )!;
    expect(last, closeTo(reached.point.dx, 1e-6));
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('a hand drifting up as it pulls tilts the fold only a little', (
    tester,
  ) async {
    await pump(tester);
    final gesture = await tester.startGesture(const Offset(380, 300));
    await gesture.moveBy(const Offset(-40, 0));
    await gesture.moveBy(const Offset(-60, -40));
    await tester.pumpAndSettle();
    final d = painter(tester).curl.direction;
    // The finger went 100 left and 40 up: 40% of that up.
    expect(d.dy / d.dx, closeTo(16 / 100, 1e-6));
    await gesture.up();
    await tester.pumpAndSettle();
  });

  group('pictures get ready ahead', () {
    /// The view over 6 pages at [page], its pictures drawn only when the
    /// test says: [asked] lists them as asked for.
    late List<int> asked;
    late List<int> warmed;
    late Map<int, Completer<ui.Image>> pending;

    Future<void> pumpHeld(WidgetTester tester, {int page = 1}) async {
      asked = [];
      warmed = [];
      pending = {};
      key = GlobalKey();
      turned = [];
      var current = page;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            pageCurlProgramProvider.overrideWithValue(AsyncData(program)),
          ],
          child: MediaQuery(
            data: const MediaQueryData(size: Size(400, 600)),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: 400,
                  height: 600,
                  child: StatefulBuilder(
                    builder: (context, setState) => PageCurlView(
                      key: key,
                      pageCount: 6,
                      page: current,
                      sheetBuilder: (i) => Text('Sheet $i'),
                      sheetImage: (i, size, ratio) {
                        asked.add(i);
                        return (pending[i] = Completer<ui.Image>()).future;
                      },
                      onWarm: warmed.add,
                      onTurned: (p) => setState(() {
                        turned.add(p);
                        current = p;
                      }),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    Future<void> draw(WidgetTester tester, int index) async {
      pending.remove(index)!.complete(blank(const Size(400, 600)));
      await tester.pump();
    }

    testWidgets('the page shown and the next first, two at a time', (
      tester,
    ) async {
      await pumpHeld(tester);
      expect(asked, [1, 2]);
      expect(warmed, [1, 2, 0, 3]);
      await draw(tester, 2);
      expect(asked, [1, 2, 0]);
      await draw(tester, 1);
      expect(asked, [1, 2, 0, 3]);
    });

    testWidgets('a turn on its way: the pages after it start loading', (
      tester,
    ) async {
      await pumpHeld(tester);
      for (final i in [1, 2, 0, 3]) {
        await draw(tester, i);
      }
      key.currentState!.turnNext();
      await tester.pump();
      // Still turning, and page 4 is already asked for.
      expect(turned, isEmpty);
      expect(asked.last, 4);
      expect(warmed, contains(4));
      await draw(tester, 4);
      await tester.pumpAndSettle();
      expect(turned, [2]);
    });
  });

  testWidgets('let go before the middle: it falls back', (tester) async {
    await pump(tester);
    await tester.timedDragFrom(
      const Offset(380, 300),
      const Offset(-100, 0),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(turned, isEmpty);
    expect(find.text('Sheet 1'), findsOneWidget);
    expect(curlPainter(), findsNothing);
  });

  testWidgets('past the middle: it turns', (tester) async {
    await pump(tester);
    await tester.timedDragFrom(
      const Offset(380, 300),
      const Offset(-300, 0),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(turned, [2]);
    expect(find.text('Sheet 2'), findsOneWidget);
  });

  testWidgets('while drags may not turn (a zoomed page), none does', (
    tester,
  ) async {
    await pump(tester, dragTurns: () => false);
    await tester.timedDragFrom(
      const Offset(380, 300),
      const Offset(-300, 0),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(turned, isEmpty);
    expect(curlPainter(), findsNothing);
    expect(find.text('Sheet 1'), findsOneWidget);
  });

  testWidgets('a drag let go of (a pinch began): it falls back, the rest of '
      'it turns nothing', (tester) async {
    await pump(tester);
    final gesture = await tester.startGesture(const Offset(380, 300));
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(-30, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(curlPainter(), findsOneWidget);
    key.currentState!.cancelDrag();
    // Further than the middle, and let go with a flick: still no turn.
    for (var i = 0; i < 5; i++) {
      await gesture.moveBy(const Offset(-40, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(turned, isEmpty);
    expect(curlPainter(), findsNothing);
    expect(find.text('Sheet 1'), findsOneWidget);
  });

  testWidgets('a flick turns, even a short one', (tester) async {
    await pump(tester);
    await tester.flingFrom(const Offset(380, 300), const Offset(-80, 0), 1500);
    await tester.pumpAndSettle();
    expect(turned, [2]);
  });

  testWidgets('from the left half: the previous page comes back', (
    tester,
  ) async {
    await pump(tester);
    await tester.timedDragFrom(
      const Offset(40, 300),
      const Offset(300, 0),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(turned, [0]);
  });

  testWidgets('no page before the first, none after the last', (tester) async {
    await pump(tester, page: 0);
    await tester.flingFrom(const Offset(40, 300), const Offset(300, 0), 1500);
    await tester.pumpAndSettle();
    expect(turned, isEmpty);

    await pump(tester, page: 4);
    key.currentState!.turnNext();
    await tester.pumpAndSettle();
    expect(turned, isEmpty);
  });

  testWidgets('the last page turned on: past the end, as a turn would be', (
    tester,
  ) async {
    await pump(tester, page: 4);
    key.currentState!.turnNext();
    await tester.pumpAndSettle();
    expect(pastEnd, 1);

    // Let go before the middle: the reader stays.
    await tester.timedDragFrom(
      const Offset(380, 300),
      const Offset(-100, 0),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(pastEnd, 1);
    // Past it, or flicked.
    await tester.timedDragFrom(
      const Offset(380, 300),
      const Offset(-300, 0),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(pastEnd, 2);
    await tester.flingFrom(const Offset(380, 300), const Offset(-80, 0), 1500);
    await tester.pumpAndSettle();
    expect(pastEnd, 3);
    expect(turned, isEmpty);
    expect(curlPainter(), findsNothing);
  });

  testWidgets('turnNext plays the turn, then the page changes', (tester) async {
    await pump(tester);
    key.currentState!.turnNext();
    await tester.pump(); // the animation starts
    await tester.pump(const Duration(milliseconds: 150));
    expect(curlPainter(), findsOneWidget, reason: 'mid-turn');
    expect(turned, isEmpty);
    await tester.pumpAndSettle();
    expect(turned, [2]);
  });

  testWidgets('after a turn its picture covers the new page, then fades', (
    tester,
  ) async {
    // The live page can take frames to draw (a PDF in a browser): the
    // picture hides that, and the page is not built again when it goes.
    await pump(tester);
    key.currentState!.turnNext();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500)); // the turn ends
    await tester.pump();
    expect(turned, [2]);
    expect(curlPainter(), findsNothing);
    expect(find.byType(RawImage), findsOneWidget);
    final live = tester.element(find.text('Sheet 2'));
    await tester.pumpAndSettle();
    expect(find.byType(RawImage), findsNothing);
    expect(tester.element(find.text('Sheet 2')), same(live));
  });

  testWidgets('two pages on whole pixels, wherever the space falls', (
    tester,
  ) async {
    // The pictures of a turn are whole pixels: pages a fraction of one off
    // them, or of another size, showed the text thinner as a turn began.
    await pump(
      tester,
      twoPages: true,
      widthOf: (_) => 601.5,
      at: const Offset(0.3, 0.6),
    );
    final left = tester.getRect(find.text('Left 1'));
    final view = tester.getRect(
      find.descendant(
        of: find.byType(PageCurlView),
        matching: find.byType(RawGestureDetector),
      ),
    );
    expect(view.size, const Size(600, 599));
    expect(view.left, view.left.roundToDouble());
    expect(view.top, view.top.roundToDouble());
    expect(left.width, isNonZero);
    // Drags still reach it where it is drawn.
    await tester.flingFrom(
      view.topLeft + const Offset(560, 300),
      const Offset(-400, 0),
      2000,
    );
    await tester.pumpAndSettle();
    expect(turned, [2]);
  });

  testWidgets('a turn onto a page of another shape: no stretched picture', (
    tester,
  ) async {
    // Off a cover of its own shape onto a page of text: the pictures were
    // drawn for the old sheet.
    await pump(tester, widthOf: (page) => page == 1 ? 300 : 400);
    key.currentState!.turnNext();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500)); // the turn ends
    await tester.pump();
    expect(turned, [2]);
    expect(find.byType(RawImage), findsNothing);
    // Nor one drawn for the new shape once it is ready.
    await tester.pump();
    await tester.pump();
    expect(find.byType(RawImage), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('Sheet 2'), findsOneWidget);
  });

  testWidgets('reduce motion: pages change without the animation', (
    tester,
  ) async {
    await pump(tester, reduceMotion: true);
    key.currentState!.turnNext();
    await tester.pump();
    expect(turned, [2]);
    expect(curlPainter(), findsNothing);
  });

  testWidgets('two quick turns, the second mid-animation: two pages', (
    tester,
  ) async {
    await pump(tester, page: 0);
    key.currentState!.turnNext();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // The first turn ends at once; the second goes on from page 1.
    key.currentState!.turnNext();
    await tester.pumpAndSettle();
    expect(turned, [1, 2]);
    expect(find.text('Sheet 2'), findsOneWidget);

    key.currentState!.turnPrevious();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    key.currentState!.turnPrevious();
    await tester.pumpAndSettle();
    expect(turned, [1, 2, 1, 0]);
  });

  testWidgets('a key held down (turns before a frame): one page each', (
    tester,
  ) async {
    await pump(tester, page: 0, reduceMotion: true);
    key.currentState!
      ..turnNext()
      ..turnNext()
      ..turnNext();
    await tester.pump();
    expect(turned, [1, 2, 3]);
  });

  testWidgets('a drag mid-animation starts from the page being turned to', (
    tester,
  ) async {
    await pump(tester, page: 0);
    key.currentState!.turnNext();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final gesture = await tester.startGesture(const Offset(380, 300));
    await gesture.moveBy(const Offset(-40, 0));
    await gesture.moveBy(const Offset(-300, 0));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(turned, [1, 2]);
  });

  testWidgets('dragged back further than the middle: it comes back', (
    tester,
  ) async {
    await pump(tester);
    await tester.timedDragFrom(
      const Offset(40, 300),
      const Offset(350, 0),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(turned, [0]);
  });

  testWidgets('dragged back only a little: it stays turned', (tester) async {
    await pump(tester);
    await tester.timedDragFrom(
      const Offset(40, 300),
      const Offset(60, 0),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(turned, isEmpty);
  });

  group('two pages', () {
    PageCurlPainter painter(WidgetTester tester) =>
        tester.widget<CustomPaint>(curlPainter()).painter! as PageCurlPainter;

    testWidgets('both at rest, side by side', (tester) async {
      await pump(tester, twoPages: true);
      expect(find.text('Left 1'), findsOneWidget);
      expect(find.text('Sheet 1'), findsOneWidget);
      expect(
        tester.getCenter(find.text('Left 1')).dx,
        lessThan(tester.getCenter(find.text('Sheet 1')).dx),
      );
    });

    testWidgets('the right page turns over the spine, the next left page on '
        'its back', (tester) async {
      await pump(tester, twoPages: true);
      final gesture = await tester.startGesture(const Offset(780, 300));
      await gesture.moveBy(const Offset(-40, 0));
      await gesture.moveBy(const Offset(-500, 0));
      await tester.pump();
      final p = painter(tester);
      expect(p.back, isNotNull, reason: "the next spread's left page");
      expect(p.underLeft, isNotNull, reason: "this spread's left page");
      await gesture.up();
      await tester.pumpAndSettle();
      expect(turned, [2]);
      expect(find.text('Left 2'), findsOneWidget);
    });

    testWidgets('let go before the spine: it falls back', (tester) async {
      await pump(tester, twoPages: true);
      await tester.timedDragFrom(
        const Offset(780, 300),
        const Offset(-300, 0),
        const Duration(seconds: 1),
      );
      await tester.pumpAndSettle();
      expect(turned, isEmpty);
    });

    testWidgets('from the left page: the previous one comes back over', (
      tester,
    ) async {
      await pump(tester, twoPages: true);
      await tester.timedDragFrom(
        const Offset(40, 300),
        const Offset(500, 0),
        const Duration(seconds: 1),
      );
      await tester.pumpAndSettle();
      expect(turned, [0]);
    });

    testWidgets('from the cover: nothing left of the spine beneath', (
      tester,
    ) async {
      await pump(tester, page: 0, twoPages: true);
      key.currentState!.turnNext();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      final p = painter(tester);
      expect(p.underLeft, isNull);
      expect(p.back, isNotNull);
      await tester.pumpAndSettle();
      expect(turned, [1]);
    });
  });

  group('right to left (a manga)', () {
    /// Whether [finder]'s text is drawn the right way round on screen.
    bool readable(WidgetTester tester, Finder finder) =>
        tester.renderObject(finder).getTransformTo(null).entry(0, 0) > 0;

    testWidgets('a drag from the left edge to the right turns to the next', (
      tester,
    ) async {
      await pump(tester, rightToLeft: true);
      await tester.timedDragFrom(
        const Offset(20, 300),
        const Offset(300, 0),
        const Duration(seconds: 1),
      );
      await tester.pumpAndSettle();
      expect(turned, [2]);
      expect(readable(tester, find.text('Sheet 2')), isTrue);
    });

    testWidgets('from the right half: the previous page comes back', (
      tester,
    ) async {
      await pump(tester, rightToLeft: true);
      await tester.timedDragFrom(
        const Offset(360, 300),
        const Offset(-300, 0),
        const Duration(seconds: 1),
      );
      await tester.pumpAndSettle();
      expect(turned, [0]);
    });

    testWidgets('two pages: the first on the right, both the right way round', (
      tester,
    ) async {
      await pump(tester, twoPages: true, rightToLeft: true);
      expect(
        tester.getCenter(find.text('Left 1')).dx,
        greaterThan(tester.getCenter(find.text('Sheet 1')).dx),
      );
      expect(readable(tester, find.text('Left 1')), isTrue);
      expect(readable(tester, find.text('Sheet 1')), isTrue);
      await tester.timedDragFrom(
        const Offset(20, 300),
        const Offset(500, 0),
        const Duration(seconds: 1),
      );
      await tester.pumpAndSettle();
      expect(turned, [2]);
    });

    // The picture lifted from the left edge, its bar and lines still
    // starting on its left: mirrored back inside the mirrored view.
    testWidgets('the page lifts from its left edge, the right way round', (
      tester,
    ) async {
      await pump(tester, rightToLeft: true, pictures: true);
      final gesture = await tester.startGesture(const Offset(20, 300));
      await gesture.moveBy(const Offset(40, 0));
      await gesture.moveBy(const Offset(140, 10));
      // The sheet glides after the finger: where it comes to rest.
      await tester.pumpAndSettle();
      expect(curlPainter(), findsOneWidget);
      await expectLater(
        find.byType(PageCurlView),
        matchesGoldenFile('goldens/view_manga_lift.png'),
      );
      await gesture.up();
      await tester.pumpAndSettle();
    });
  });
}
