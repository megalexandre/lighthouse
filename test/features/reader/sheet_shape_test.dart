import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/sheet_shape.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const wide = Size(1600, 900);
  const phoneUp = Size(411, 914);
  const phoneOnSide = Size(914, 411);
  // The space one page gets on the desk, beside the window's edges.
  const wideRoom = Size(1520, 820);

  /// A comic's or PDF's page (or an EPUB's picture of a page): its own
  /// [aspect]; a page of text (EPUB): null.
  SheetShape shape(
    double? aspect, {
    Size screen = wide,
    Size room = wideRoom,
    bool bleed = true,
    bool twoPages = false,
    bool small = false,
  }) => SheetShape.of(
    screen: screen,
    room: room,
    ownAspect: aspect,
    bleed: bleed,
    twoPages: twoPages,
    small: small,
  );

  group('a page of its own shape, whatever the format', () {
    test('a single page on a wide screen keeps its shape, on the desk', () {
      final single = shape(2 / 3);
      expect(single.fills, isFalse);
      expect(single.aspect, 2 / 3);
    });

    test('a double page on a wide screen is the whole screen', () {
      final double = shape(4 / 3);
      expect(double.fills, isTrue);
      expect(double.aspect, 4 / 3);
    });

    test('a page about the screen\'s shape is the whole screen: a phone held '
        'up', () {
      expect(shape(0.5, screen: phoneUp, small: true).fills, isTrue);
    });

    test('a single page keeps its shape on a phone on its side', () {
      expect(shape(2 / 3, screen: phoneOnSide, small: true).fills, isFalse);
    });

    test('in a window (no bars over the page): always on the desk', () {
      expect(shape(4 / 3, bleed: false).fills, isFalse);
    });

    test('two pages side by side: an open book on the desk', () {
      expect(shape(4 / 3, twoPages: true).fills, isFalse);
    });
  });

  group('a page of text (EPUB)', () {
    test('a book\'s shape, as large as fits', () {
      expect(shape(null).aspect, 0.72);
      expect(shape(null, room: const Size(300, 1000)).aspect, 0.55);
      expect(shape(null, room: Size.zero).aspect, 2 / 3);
    });

    test('on a wide screen: on the desk; on a phone on its side: the whole '
        'screen, a book\'s shape too narrow for lines', () {
      expect(shape(null).fills, isFalse);
      expect(shape(null, screen: phoneOnSide, small: true).fills, isTrue);
    });

    test('the sheet text is laid out for does not follow the page shown', () {
      // A double page fills the screen; the text around it stays a book.
      final double = shape(4 / 3);
      expect(double.fills, isTrue);
      expect(double.textFills, isFalse);
      expect(double.textFills, shape(null).textFills);
    });
  });

  group('the book\'s sheets (BookShapes)', () {
    test('single pages cut a little apart share one sheet: their median', () {
      final shapes = BookShapes.of([0.70, 0.66, 0.68, 0.71, 0.69]);
      expect(shapes.singlePage, 0.69);
      for (final page in [0.70, 0.66, 0.68]) {
        expect(shapes.of(page), 0.69);
      }
    });

    test('a double page has a sheet of its own, the same for all', () {
      final shapes = BookShapes.of([0.7, 1.4, 0.7, 1.36, 1.44]);
      expect(shapes.singlePage, 0.7);
      expect(shapes.doublePage, 1.4);
      expect(shapes.of(1.36), 1.4);
    });

    test('an even count takes the middle of the two middle pages', () {
      expect(
        BookShapes.of([0.6, 0.7, 0.8, 0.9]).singlePage,
        closeTo(0.75, 1e-9),
      );
    });

    test('a cover cut apart does not move the sheet', () {
      expect(BookShapes.of([0.5, 0.7, 0.7, 0.7]).singlePage, 0.7);
    });

    test('no double page in the book: one shows in its own shape', () {
      final shapes = BookShapes.of([0.7, 0.7]);
      expect(shapes.doublePage, isNull);
      expect(shapes.of(1.3), 1.3);
    });

    test('no pictures (an EPUB of text): every page its own shape', () {
      expect(BookShapes.of(const []), BookShapes.none);
      expect(BookShapes.none.of(0.6), 0.6);
    });

    test('a shape that cannot be one is left out', () {
      final shapes = BookShapes.of([0.7, double.nan, 0, double.infinity]);
      expect(shapes.singlePage, 0.7);
      expect(shapes.doublePage, isNull);
    });
  });

  group('where a picture of a page goes (placePage)', () {
    const sheet = Size(200, 300);
    const book = 2 / 3;

    test('pages cut a little apart all fill the sheet, a hair trimmed', () {
      for (final own in [190 / 300, 200 / 300, 210 / 300]) {
        final place = placePage(sheet, book: book, own: own);
        expect(place.clip, Offset.zero & sheet);
        expect(place.page.left, lessThanOrEqualTo(0));
        expect(place.page.top, lessThanOrEqualTo(0));
        expect(place.page.right, greaterThanOrEqualTo(200));
        expect(place.page.bottom, greaterThanOrEqualTo(300));
        expect(place.page.center, sheet.center(Offset.zero));
      }
    });

    test('a page cut a little wider is no lower than the others', () {
      final wider = placePage(sheet, book: book, own: 210 / 300);
      expect(wider.page.top, closeTo(0, 1e-9));
      expect(wider.page.width, closeTo(210, 1e-9));
    });

    test('a page far from the book\'s shape is whole, in the middle', () {
      // A double page in its half of an open book.
      final place = placePage(sheet, book: book, own: 4 / 3);
      expect(place.page, const Rect.fromLTWH(0, 75, 200, 150));
    });

    test('on a sheet of another shape (the whole screen), the book\'s page '
        'sits in the middle, the same for all', () {
      const screen = Size(400, 300);
      final a = placePage(screen, book: book, own: 190 / 300);
      final b = placePage(screen, book: book, own: 210 / 300);
      expect(a.clip, const Rect.fromLTWH(100, 0, 200, 300));
      expect(b.clip, a.clip);
    });
  });
}
