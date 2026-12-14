import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/epub.dart';
import '../../../support/fakes.dart';
import 'world.dart';

/// Usage: Given a manga {'book-manga'} as {'cbz'} with a page, then a double page
///
/// Two pages: one 200 × 300, then two pages scanned as one, 400 × 300. As a
/// comic ({'cbz'}) or made into an EPUB ({'epub'}), a chapter per page.
Future<void> aMangaAsWithAPageThenADoublePage(
  WidgetTester tester,
  String itemId,
  String format,
) async {
  final single = greyPng(200, 300);
  final wide = greyPng(400, 300, grey: 0x40);
  final bytes = switch (format) {
    'cbz' => ZipEncoder().encode(
      Archive()
        ..add(ArchiveFile.bytes('001.png', Uint8List.fromList(single)))
        ..add(ArchiveFile.bytes('002.png', Uint8List.fromList(wide))),
    ),
    'epub' => epubBytes(
      ['<img src="../p1.png"/>', '<img src="../p2.png"/>'],
      files: {'p1.png': single, 'p2.png': wide},
    ),
    _ => throw ArgumentError.value(format, 'format'),
  };
  final dir = Directory.systemTemp.createTempSync('jf-manga-');
  addTearDown(() => dir.deleteSync(recursive: true));
  final file = File('${dir.path}/manga.$format')..writeAsBytesSync(bytes);
  final base = format == 'cbz' ? TestItems.testComic : TestItems.testNovel;
  app.library.books = [base.copyWith(id: itemId, name: 'Manga')];
  app.books.extraFiles[itemId] = file.path;
}
