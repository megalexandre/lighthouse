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
) async => giveManga(itemId, format, [
  greyPng(200, 300),
  greyPng(400, 300, grey: 0x40),
]);

/// Puts a manga of [pages] (encoded pictures, in order) in the library as
/// [itemId]: a comic ({'cbz'}) or an EPUB ({'epub'}), a chapter per page.
/// [rightToLeft]: it says so, as each format does (a comic's ComicInfo.xml,
/// an EPUB's spine).
void giveManga(
  String itemId,
  String format,
  List<List<int>> pages, {
  bool rightToLeft = false,
}) {
  final names = [for (var i = 0; i < pages.length; i++) 'p${i + 1}.png'];
  final comic = Archive();
  for (var i = 0; i < pages.length; i++) {
    comic.add(ArchiveFile.bytes(names[i], Uint8List.fromList(pages[i])));
  }
  if (rightToLeft) {
    comic.add(
      ArchiveFile.string(
        'ComicInfo.xml',
        '<ComicInfo><Manga>YesAndRightToLeft</Manga></ComicInfo>',
      ),
    );
  }
  final bytes = switch (format) {
    'cbz' => ZipEncoder().encode(comic),
    'epub' => epubBytes(
      [for (final name in names) '<img src="../$name"/>'],
      files: {for (var i = 0; i < pages.length; i++) names[i]: pages[i]},
      rightToLeft: rightToLeft,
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
