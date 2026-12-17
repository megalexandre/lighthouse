import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/page_zoom.dart';

void main() {
  const view = Size(400, 600);

  /// Where the page's point [p] shows.
  Offset shown(PageZoom zoom, Offset p) => zoom.offset + p * zoom.scale;

  group('zoomTo', () {
    test('keeps the point under the fingers where it is', () {
      const focal = Offset(100, 200);
      final zoom = PageZoom.none.zoomTo(2, focal, view);
      expect(zoom.scale, 2);
      expect(shown(zoom, focal), focal);
      final further = zoom.zoomTo(3, const Offset(300, 400), view);
      // The page's point that was under (300, 400) at 2×.
      final p = (const Offset(300, 400) - zoom.offset) / 2;
      expect(shown(further, p), const Offset(300, 400));
    });

    test('goes no smaller than the page at rest, nor past the limit', () {
      expect(PageZoom.none.zoomTo(0.5, Offset.zero, view), PageZoom.none);
      expect(
        PageZoom.none.zoomTo(10, Offset.zero, view).scale,
        PageZoom.maxScale,
      );
    });

    test('at an edge, the page stays over the view', () {
      // Zooming in on the top left corner, then out on the bottom right:
      // no desk shows at either.
      final zoom = PageZoom.none
          .zoomTo(3, Offset.zero, view)
          .zoomTo(1.5, const Offset(400, 600), view);
      expect(zoom.offset.dx, inInclusiveRange(400 * (1 - 1.5), 0));
      expect(zoom.offset.dy, inInclusiveRange(600 * (1 - 1.5), 0));
    });
  });

  group('panBy', () {
    test('moves the page with the finger, up to its edges', () {
      final zoom = PageZoom.none.zoomTo(2, const Offset(200, 300), view);
      expect(zoom.offset, const Offset(-200, -300));
      expect(
        zoom.panBy(const Offset(50, -20), view).offset,
        const Offset(-150, -320),
      );
      expect(
        zoom.panBy(const Offset(1000, -1000), view).offset,
        const Offset(0, -600),
      );
    });

    test('does nothing to the page at rest', () {
      expect(PageZoom.none.panBy(const Offset(30, 30), view), PageZoom.none);
    });
  });

  test('the edges that show', () {
    final middle = PageZoom.none.zoomTo(2, const Offset(200, 300), view);
    expect(middle.atLeft(view), isFalse);
    expect(middle.atRight(view), isFalse);
    final left = middle.panBy(const Offset(1000, 0), view);
    expect(left.atLeft(view), isTrue);
    expect(left.atRight(view), isFalse);
    final right = middle.panBy(const Offset(-1000, 0), view);
    expect(right.atRight(view), isTrue);
    expect(PageZoom.none.atLeft(view) && PageZoom.none.atRight(view), isTrue);
  });

  test('a pinch let go barely in is back at rest', () {
    expect(const PageZoom(scale: 1.03).settled, PageZoom.none);
    const zoom = PageZoom(scale: 1.5, offset: Offset(-10, -10));
    expect(zoom.settled, zoom);
  });

  test('the wheel: up zooms in, down out, about a step a notch', () {
    expect(wheelZoomFactor(-100), closeTo(PageZoom.step, 1e-9));
    expect(wheelZoomFactor(100), closeTo(1 / PageZoom.step, 1e-9));
    expect(wheelZoomFactor(0), 1);
  });

  testWidgets('the page is laid out at the zoom once it stays still', (
    tester,
  ) async {
    Size? laidOut;
    Widget at(PageZoom zoom) => Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: SizedBox.fromSize(
          size: view,
          child: ZoomedView(
            zoom: zoom,
            child: LayoutBuilder(
              builder: (context, constraints) {
                laidOut = constraints.biggest;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpWidget(at(PageZoom.none));
    expect(laidOut, view);
    final zoom = PageZoom.none.zoomTo(2, const Offset(200, 300), view);
    await tester.pumpWidget(at(zoom));
    // Drawn larger at once, laid out larger a moment later.
    expect(laidOut, view);
    await tester.pump(ZoomedView.settleTime);
    expect(laidOut, view * 2);
    await tester.pumpWidget(at(PageZoom.none));
    expect(laidOut, view);
  });

  testWidgets('a tap finds the point of the page under it', (tester) async {
    Offset? tapped;
    final zoom = PageZoom.none.zoomTo(2, Offset.zero, view);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox.fromSize(
            size: view,
            child: ZoomedView(
              zoom: zoom,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => tapped = d.localPosition,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(ZoomedView.settleTime);
    await tester.tapAt(const Offset(100, 100));
    // Laid out at 2×: the page's (50, 50) is the child's (100, 100).
    expect(tapped, const Offset(100, 100));
  });
}
