import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

import 'epub/epub_book.dart';

/// What kind of book a file is, told by its content (the server's names
/// and types vary; the bytes do not).
enum BookFormat {
  pdf,

  /// A zip of page images (.cbz).
  comic,

  /// A zip with an EPUB package (mimetype application/epub+zip).
  epub,

  /// Anything else (e.g. .cbr, a RAR: not read yet).
  unknown,
}

/// The format of a book file, from its first bytes (and, for a zip, from
/// its EPUB "mimetype" entry).
BookFormat detectBookFormat(Uint8List bytes) => switch (headFormat(bytes)) {
  HeadFormat.pdf => BookFormat.pdf,
  HeadFormat.zip => readZipBook(bytes).format,
  HeadFormat.unknown => BookFormat.unknown,
};

/// What the first bytes of a file say: enough to tell a PDF (opened from
/// the file, not read into memory) from a zip (read whole, see
/// [readZipBook]). [headLength] bytes are enough.
enum HeadFormat { pdf, zip, unknown }

const headLength = 8;

HeadFormat headFormat(Uint8List head) {
  if (_startsWith(head, '%PDF-')) return HeadFormat.pdf;
  if (_startsWith(head, 'PK\u0003\u0004')) return HeadFormat.zip;
  return HeadFormat.unknown;
}

/// What a zip book holds: [BookFormat.epub] with its content ([epub]; null
/// when it cannot be read), [BookFormat.comic] with its page images in
/// reading order, or [BookFormat.unknown] (no images, or not a readable
/// zip). [rightToLeft]: a comic that says it is read from right to left
/// (see [comicReadsRightToLeft]). Plain data, so it can come back from an
/// isolate.
typedef ZipBook = ({
  BookFormat format,
  List<Uint8List> pages,
  EpubBook? epub,
  bool rightToLeft,
});

ZipBook readZipBook(Uint8List bytes) => readingZipBook(bytes).last!;

/// [readZipBook] cut between frames: a step about every [slice], then a
/// frame goes by. For a browser, which has no other thread to read a big
/// book on: there it would hold the page still, its loading ring too.
Future<ZipBook> readZipBookGradually(
  Uint8List bytes, {
  Duration slice = const Duration(milliseconds: 8),
}) async {
  final clock = Stopwatch()..start();
  for (final step in readingZipBook(bytes)) {
    if (step != null) return step;
    if (clock.elapsed >= slice) {
      await Future<void>.delayed(Duration.zero);
      clock.reset();
    }
  }
  throw StateError('a zip read to its end without a book');
}

/// [readZipBook] a step at a time: null after each chapter, page or image
/// read, then the book (always one: [BookFormat.unknown] when not a
/// readable zip).
Iterable<ZipBook?> readingZipBook(Uint8List bytes) sync* {
  const none = (
    format: BookFormat.unknown,
    pages: <Uint8List>[],
    epub: null,
    rightToLeft: false,
  );
  final Archive zip;
  final bool isEpub;
  try {
    zip = ZipDecoder().decodeBytes(bytes);
    final mimetype = zip.findFile('mimetype');
    isEpub =
        mimetype != null &&
        utf8.decode(mimetype.content).trim() == 'application/epub+zip';
  } on Object {
    yield none;
    return;
  }
  if (isEpub) {
    EpubBook? epub;
    final steps = EpubBook.reading(zip).iterator;
    while (true) {
      try {
        if (!steps.moveNext()) break;
      } on Object {
        // An EPUB, but a broken one.
        break;
      }
      final step = steps.current;
      if (step == null) {
        yield null;
      } else {
        epub = step;
      }
    }
    yield (
      format: BookFormat.epub,
      pages: <Uint8List>[],
      epub: epub,
      rightToLeft: false,
    );
    return;
  }
  final pages = <Uint8List>[];
  try {
    for (final f in comicPages(zip)) {
      pages.add(imageBytes(f));
      yield null;
    }
  } on Object {
    yield none;
    return;
  }
  yield pages.isEmpty
      ? none
      : (
          format: BookFormat.comic,
          pages: pages,
          epub: null,
          rightToLeft: comicReadsRightToLeft(zip),
        );
}

/// Whether a comic says it is a manga read from right to left: its
/// ComicInfo.xml (the ComicRack metadata most tools write) has
/// `<Manga>YesAndRightToLeft</Manga>`. Plain "Yes" only says manga, not
/// the order of its pages. Anything unreadable: left to right.
bool comicReadsRightToLeft(Archive zip) {
  final info = zip.files
      .where((f) => f.isFile && f.name.toLowerCase() == 'comicinfo.xml')
      .firstOrNull;
  if (info == null) return false;
  try {
    final manga = XmlDocument.parse(
      utf8.decode(info.content, allowMalformed: true),
    ).findAllElements('Manga').firstOrNull;
    return manga?.innerText.trim().toLowerCase() == 'yesandrighttoleft';
  } on Object {
    return false;
  }
}

bool _startsWith(Uint8List bytes, String prefix) {
  if (bytes.length < prefix.length) return false;
  for (var i = 0; i < prefix.length; i++) {
    if (bytes[i] != prefix.codeUnitAt(i)) return false;
  }
  return true;
}

/// [file]'s bytes, in a buffer of their own. A file stored uncompressed
/// (most comics' JPEGs) comes out of the zip as a view into the whole zip,
/// and a browser without ImageDecoder (Chrome on plain http, not
/// localhost) decodes an image from its view's whole buffer: the zip, not
/// the page, and the page stays blank.
Uint8List imageBytes(ArchiveFile file) {
  final bytes = file.content;
  return bytes.offsetInBytes == 0 &&
          bytes.lengthInBytes == bytes.buffer.lengthInBytes
      ? bytes
      : Uint8List.fromList(bytes);
}

const _imageExtensions = {'.jpg', '.jpeg', '.png', '.gif', '.webp', '.bmp'};

/// The page images of a comic, in reading order: by name, numbers compared
/// as numbers ("page2" before "page10"), folders and other files left out.
List<ArchiveFile> comicPages(Archive zip) {
  final pages = [
    for (final f in zip.files)
      if (f.isFile &&
          !f.name.split('/').last.startsWith('.') &&
          _imageExtensions.any((e) => f.name.toLowerCase().endsWith(e)))
        f,
  ]..sort((a, b) => compareNatural(a.name, b.name));
  return pages;
}

final _chunk = RegExp(r'\d+|\D+');

/// Compares [a] and [b] with runs of digits taken as numbers.
int compareNatural(String a, String b) {
  final pa = _chunk.allMatches(a.toLowerCase()).map((m) => m[0]!).toList();
  final pb = _chunk.allMatches(b.toLowerCase()).map((m) => m[0]!).toList();
  for (var i = 0; i < pa.length && i < pb.length; i++) {
    final (x, y) = (pa[i], pb[i]);
    final (nx, ny) = (int.tryParse(x), int.tryParse(y));
    final c = nx != null && ny != null ? nx.compareTo(ny) : x.compareTo(y);
    if (c != 0) return c;
  }
  return pa.length.compareTo(pb.length);
}
