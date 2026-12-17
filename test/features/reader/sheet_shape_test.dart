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
}
