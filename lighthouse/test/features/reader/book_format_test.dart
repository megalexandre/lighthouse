import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/core/failure.dart';
import 'package:lighthouse/features/reader/data/book_document.dart';
import 'package:lighthouse/features/reader/data/book_format.dart';
import 'package:lighthouse/features/reader/data/book_source.dart';
import 'package:lighthouse/features/reader/data/epub/epub_document.dart';
import 'package:lighthouse/features/reader/data/epub/epub_layout.dart';
import 'package:lighthouse/features/reader/data/reading_position.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/epub.dart';
import '../../support/fakes.dart';

void main() {
  Uint8List fixture(String id) =>
      File(FakeBookRepository.files[id]!).readAsBytesSync();

  test('formats are told by content', () {
    expect(detectBookFormat(fixture('book-pdf')), BookFormat.pdf);
    expect(detectBookFormat(fixture('book-comic')), BookFormat.comic);
    expect(detectBookFormat(fixture('book-epub')), BookFormat.epub);
    expect(
      detectBookFormat(Uint8List.fromList('hello'.codeUnits)),
      BookFormat.unknown,
    );
    // A zip with no images is no comic.
    final empty = ZipEncoder().encode(
      Archive()..add(ArchiveFile.string('a.txt', 'x')),
    );
    expect(detectBookFormat(Uint8List.fromList(empty)), BookFormat.unknown);
  });

  test('comic pages: images only, numbers in order', () {
    final zip = Archive();
    for (final name in [
      '10.png',
      '2.png',
      '1.jpg',
      'notes.txt',
      '__MACOSX/',
      '.hidden.png',
    ]) {
      zip.add(ArchiveFile.string(name, 'x'));
    }
    expect(comicPages(zip).map((f) => f.name), ['1.jpg', '2.png', '10.png']);
    expect(compareNatural('page2', 'page10'), lessThan(0));
    expect(compareNatural('Page 1', 'page 1'), 0);
  });

  test('the fixture comic has its 5 pages in order', () async {
    // Unzipped in another isolate: the pages come back as plain bytes.
    final doc = await openBook(
      BookFile(FakeBookRepository.files['book-comic']!),
    );
    expect(doc, isA<ComicBookDocument>());
    expect(doc.pageCount, 5);
  });

  test('the first bytes are enough to tell a PDF from a zip', () {
    Uint8List head(String id) =>
        Uint8List.sublistView(fixture(id), 0, headLength);
    expect(headFormat(head('book-pdf')), HeadFormat.pdf);
    expect(headFormat(head('book-comic')), HeadFormat.zip);
    expect(headFormat(head('book-epub')), HeadFormat.zip);
    expect(headFormat(Uint8List(0)), HeadFormat.unknown);
  });

  test('a zip book: its pages, by name, as bytes', () {
    final zip = Archive()
      ..add(ArchiveFile.bytes('p10.png', Uint8List.fromList([10])))
      ..add(ArchiveFile.bytes('p2.png', Uint8List.fromList([2])))
      ..add(ArchiveFile.string('info.txt', 'x'));
    final book = readZipBook(Uint8List.fromList(ZipEncoder().encode(zip)));
    expect(book.format, BookFormat.comic);
    expect(book.pages.map((p) => p.single), [2, 10]);
    expect(
      readZipBook(Uint8List.fromList([1, 2, 3])).format,
      BookFormat.unknown,
    );
  });

  test('a comic whose ComicInfo.xml says so reads right to left', () {
    ZipBook comic([String? info]) {
      final zip = Archive()
        ..add(ArchiveFile.bytes('p1.png', Uint8List.fromList([1])));
      if (info != null) zip.add(ArchiveFile.string('ComicInfo.xml', info));
      return readZipBook(Uint8List.fromList(ZipEncoder().encode(zip)));
    }

    String info(String manga) =>
        '<?xml version="1.0"?><ComicInfo><Title>x</Title>'
        '<Manga>$manga</Manga></ComicInfo>';

    expect(comic(info('YesAndRightToLeft')).rightToLeft, isTrue);
    // Manga, but nothing said of the order of its pages.
    expect(comic(info('Yes')).rightToLeft, isFalse);
    expect(comic(info('No')).rightToLeft, isFalse);
    expect(comic().rightToLeft, isFalse);
    expect(comic('<not xml').rightToLeft, isFalse);
    // Not a page: ComicInfo.xml is no image.
    expect(comic(info('YesAndRightToLeft')).pages, hasLength(1));
  });

  test('images stored uncompressed get buffers of their own', () {
    // A view into the zip would be decoded as the whole zip by a browser
    // without ImageDecoder (plain http): a blank page.
    Uint8List stored(Archive zip) {
      for (final f in zip.files) {
        f.compression = CompressionType.none;
      }
      return Uint8List.fromList(ZipEncoder().encode(zip));
    }

    bool own(Uint8List b) =>
        b.offsetInBytes == 0 && b.lengthInBytes == b.buffer.lengthInBytes;

    final comic = readZipBook(
      stored(
        Archive()
          ..add(ArchiveFile.bytes('p1.png', Uint8List.fromList([1, 2])))
          ..add(ArchiveFile.bytes('p2.png', Uint8List.fromList([3, 4]))),
      ),
    );
    expect(comic.pages.map((p) => p.toList()), [
      [1, 2],
      [3, 4],
    ]);
    expect(comic.pages.every(own), isTrue);

    final epub = readZipBook(
      stored(
        buildEpub(
          ['<p>x</p><p><img src="../img.png"/></p>'],
          files: {
            'img.png': [5, 6],
            'cover.png': [7, 8],
          },
          cover: 'cover.png',
        ),
      ),
    ).epub!;
    expect(epub.images.keys, containsAll(['OEBPS/img.png', 'OEBPS/cover.png']));
    expect(epub.images.values.every(own), isTrue);
  });

  test('read between frames (a browser): the same book as at once', () async {
    String describe(ZipBook b) => [
      b.format.name,
      b.pages.map((p) => p.length).join(','),
      if (b.epub case final e?) ...[
        '${e.chapters.length} chapters',
        '${e.length} characters',
        e.images.keys.join(','),
      ],
    ].join(' | ');
    for (final bytes in [
      File(FakeBookRepository.files['book-epub']!).readAsBytesSync(),
      File(FakeBookRepository.files['book-comic']!).readAsBytesSync(),
      Uint8List.fromList(ZipEncoder().encode(buildEpub(['<p>x</p>']))),
      Uint8List.fromList(ZipEncoder().encode(buildEpub(['<div> </div>']))),
      Uint8List.fromList([1, 2, 3]),
    ]) {
      // A frame after every step.
      final gradual = await readZipBookGradually(bytes, slice: Duration.zero);
      expect(describe(gradual), describe(readZipBook(bytes)));
    }
    final steps = readingZipBook(
      File(FakeBookRepository.files['book-epub']!).readAsBytesSync(),
    ).toList();
    expect(steps.where((s) => s == null), isNotEmpty, reason: 'in steps');
    expect(steps.last?.epub, isNotNull);
  });

  test('from memory too (a browser): a comic, an EPUB, and junk', () async {
    Future<BookDocument> fromBytes(String id) => openBook(
      BookBytes(File(FakeBookRepository.files[id]!).readAsBytesSync()),
    );
    final comic = await fromBytes('book-comic');
    addTearDown(comic.dispose);
    expect(comic, isA<ComicBookDocument>());
    expect(comic.pageCount, 5);
    final novel = await fromBytes('book-epub');
    addTearDown(novel.dispose);
    expect(novel, isA<EpubBookDocument>());
    await expectLater(
      openBook(BookBytes(Uint8List.fromList('hello world'.codeUnits))),
      throwsA(isA<NotReadable>()),
    );
    // Shorter than a format's mark.
    await expectLater(
      openBook(BookBytes(Uint8List(3))),
      throwsA(isA<NotReadable>()),
    );
  });

  test('anything else is not readable, without reading it all', () async {
    final dir = await Directory.systemTemp.createTemp('jf-book-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/x')..writeAsStringSync('hello world');
    await expectLater(
      openBook(BookFile(file.path)),
      throwsA(isA<NotReadable>()),
    );
  });

  testWidgets('a comic page image: one decode, at the size asked for', (
    tester,
  ) async {
    await tester.runAsync(() async {
      // A tall scan, 1200 × 1800, as PNG.
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawColor(const Color(0xFF336699), BlendMode.src);
      final scan = await recorder.endRecording().toImage(1200, 1800);
      final png = (await scan.toByteData(format: ui.ImageByteFormat.png))!;
      scan.dispose();
      final doc = ComicBookDocument([png.buffer.asUint8List()]);

      final page = await doc.pageImage(
        0,
        const Size(400, 400),
        PageColors.plain,
      );
      expect((page.width, page.height), (267, 400));
      page.dispose();
      expect(doc.pageAspectRatio(0), closeTo(2 / 3, 1e-9));
    });
  });

  test('an EPUB opens: no pages until laid out for a size', () async {
    final doc = await openBook(
      BookFile(FakeBookRepository.files['book-epub']!),
    );
    addTearDown(doc.dispose);
    expect(doc.reflowable, isTrue);
    expect(doc.pageCount, 0);
    const type = EpubTypography();
    expect(doc.layout(const Size(400, 600), type), isTrue);
    expect(doc.pageCount, 4); // The cover, then a chapter a page.
    expect(doc.layout(const Size(400, 600), type), isFalse);
    // Other type: cut again.
    expect(
      doc.layout(const Size(400, 600), const EpubTypography(fontSize: 30)),
      isTrue,
    );
  });

  test('a broken EPUB says so', () async {
    final dir = await Directory.systemTemp.createTemp('jf-book-');
    addTearDown(() => dir.delete(recursive: true));
    final zip = Archive()
      ..add(ArchiveFile.string('mimetype', 'application/epub+zip'));
    final file = File('${dir.path}/x.epub')
      ..writeAsBytesSync(ZipEncoder().encode(zip));
    await expectLater(
      openBook(BookFile(file.path)),
      throwsA(isA<NotReadable>()),
    );
  });

  group('position ↔ page, on the 12.4 scale (10000 ticks a page)', () {
    test('both ways', () {
      expect(positionForPage(2, 5, 50000), 20000);
      expect(pageForPosition(20000, 5, 50000), 2);
      expect(pageForPosition(0, 5, 50000), 0);
    });

    test('a length that is not 10000 a page is followed', () {
      // e.g. a server that counts the book as 100 units.
      expect(positionForPage(1, 4, 100), 25);
      expect(pageForPosition(75, 4, 100), 3);
    });

    test('no length: 10000 a page', () {
      expect(positionForPage(3, 10, null), 30000);
      expect(pageForPosition(30000, 10, null), 3);
      // An EPUB's place, as a fraction, the same way.
      expect(positionForFraction(0.3, 10, null), 30000);
      expect(fractionForPosition(30000, 10, null), 0.3);
      expect(fractionForPosition(30000, 0, null), 0, reason: 'no pages yet');
    });

    test('out of range is clamped to the book', () {
      expect(pageForPosition(999999, 5, 50000), 4);
      expect(pageForPosition(-1, 5, 50000), 0);
    });
  });
}
