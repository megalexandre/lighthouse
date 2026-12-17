import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/data/epub/epub_book.dart';
import 'package:lighthouse/features/reader/data/epub/epub_comic_document.dart';
import 'package:lighthouse/features/reader/data/epub/epub_document.dart';
import 'package:lighthouse/features/reader/data/epub/epub_layout.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/epub.dart';

void main() {
  /// A manga made into an EPUB: [count] chapters, one picture each.
  EpubBook manga(int count, {bool rightToLeft = false, String? nav}) =>
      EpubBook.read(
        buildEpub(
          [for (var i = 0; i < count; i++) '<img src="../p$i.png"/>'],
          files: {for (var i = 0; i < count; i++) 'p$i.png': greyPng(200, 300)},
          rightToLeft: rightToLeft,
          nav: nav,
        ),
      );

  /// The same, as Calibre makes it from a PDF: one chapter, [count]
  /// pictures in it, each after an anchor (p1, p2...).
  EpubBook oneChapter(int count, {String? nav}) => EpubBook.read(
    buildEpub(
      [
        [
          for (var i = 0; i < count; i++)
            '<p><a id="p${i + 1}"></a><img src="../p$i.png"/></p>',
        ].join(),
      ],
      files: {for (var i = 0; i < count; i++) 'p$i.png': greyPng(200, 300)},
      nav: nav,
    ),
  );

  group('a book of pictures', () {
    test('one picture to a chapter, nothing else: a manga', () {
      expect(manga(3).isPictureBook, isTrue);
    });

    test('wrapped in an SVG, as fixed-layout manga often are', () {
      final book = EpubBook.read(
        buildEpub(
          [
            for (var i = 0; i < 2; i++)
              '<svg xmlns="http://www.w3.org/2000/svg" '
                  'xmlns:xlink="http://www.w3.org/1999/xlink">'
                  '<image xlink:href="../p$i.png"/></svg>',
          ],
          files: {for (var i = 0; i < 2; i++) 'p$i.png': greyPng(200, 300)},
        ),
      );
      expect(book.isPictureBook, isTrue);
    });

    test('all in one chapter, as Calibre makes one from a PDF', () {
      expect(oneChapter(4).isPictureBook, isTrue);
    });

    test('a chapter of text: a book, read as one', () {
      final book = EpubBook.read(
        buildEpub(
          ['<img src="../p0.png"/>', '<p>Once upon a time.</p>'],
          files: {'p0.png': greyPng(200, 300)},
        ),
      );
      expect(book.isPictureBook, isFalse);
    });

    test('a picture with a caption: a book', () {
      final book = EpubBook.read(
        buildEpub(
          ['<img src="../p0.png"/><p>A caption.</p>'],
          files: {'p0.png': greyPng(200, 300)},
        ),
      );
      expect(book.isPictureBook, isFalse);
    });

    test('the spine says right to left', () {
      expect(manga(2, rightToLeft: true).rightToLeft, isTrue);
      expect(manga(2).rightToLeft, isFalse);
    });
  });

  group('read as a comic', () {
    test('a page each, turning the way the book says', () {
      final doc = EpubComicDocument(manga(4, rightToLeft: true));
      addTearDown(doc.dispose);
      expect(doc.pageCount, 4);
      expect(doc.reflowable, isFalse);
      expect(doc.rightToLeft, isTrue);
      expect(doc.pageAspectRatio(0), closeTo(2 / 3, 1e-9));
    });

    test('its places are the EPUB\'s: a page here is where it is laid out '
        'as an EPUB', () {
      final book = manga(5);
      final comic = EpubComicDocument(book);
      final laidOut = EpubBookDocument(book);
      addTearDown(comic.dispose);
      addTearDown(laidOut.dispose);
      laidOut.layout(const Size(400, 600), const EpubTypography());
      expect(laidOut.pageCount, comic.pageCount);
      for (var page = 0; page < comic.pageCount; page++) {
        expect(comic.fractionOf(page), laidOut.fractionOf(page));
        expect(comic.pageAt(laidOut.fractionOf(page)), page);
      }
      // A page's fraction back from the server a hair under it.
      expect(comic.pageAt(comic.fractionOf(3) - 1e-9), 3);
    });

    test('the contents go to the pages their chapters start', () async {
      final doc = EpubComicDocument(
        manga(
          4,
          nav:
              '<nav epub:type="toc"><ol>'
              '<li><a href="text/ch0.xhtml">Cover</a></li>'
              '<li><a href="text/ch2.xhtml">Chapter 1</a></li>'
              '</ol></nav>',
        ),
      );
      addTearDown(doc.dispose);
      final toc = await doc.contents();
      expect(toc.map((e) => e.title), ['Cover', 'Chapter 1']);
      expect(toc.map((e) => doc.pageAt(e.fraction)), [0, 2]);
    });

    test('all in one chapter: a page each picture, where the EPUB laid out '
        'has it', () {
      final book = oneChapter(5);
      final comic = EpubComicDocument(book);
      final laidOut = EpubBookDocument(book);
      addTearDown(comic.dispose);
      addTearDown(laidOut.dispose);
      laidOut.layout(const Size(400, 600), const EpubTypography());
      expect(comic.pageCount, 5);
      expect(laidOut.pageCount, comic.pageCount);
      for (var page = 0; page < comic.pageCount; page++) {
        expect(comic.fractionOf(page), laidOut.fractionOf(page));
      }
    });

    test('all in one chapter: the contents go to their anchors', () async {
      final doc = EpubComicDocument(
        oneChapter(
          5,
          nav:
              '<nav epub:type="toc"><ol>'
              '<li><a href="text/ch0.xhtml#p1">Start</a></li>'
              '<li><a href="text/ch0.xhtml#p4">Chapter 1</a></li>'
              '</ol></nav>',
        ),
      );
      addTearDown(doc.dispose);
      final toc = await doc.contents();
      expect(toc.map((e) => doc.pageAt(e.fraction)), [0, 3]);
    });
  });
}
