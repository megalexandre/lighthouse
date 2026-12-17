import '../book_document.dart';
import 'epub_book.dart';

/// A book of pictures in an EPUB (see [EpubBook.isPictureBook]), read as a
/// comic: its pages, and their shapes, known as it opens, not laid out for
/// the window; drawn at the size shown; zoomed in. Places in it stay the
/// EPUB's, a fraction of its characters (an image is one), so the server's
/// percentage, other clients and the bookmarks agree with it as an EPUB.
class EpubComicDocument extends ComicBookDocument {
  EpubComicDocument(this.book)
    : _starts = _pageStarts(book),
      super([
        for (final chapter in book.chapters)
          for (final block in chapter.blocks)
            book.images[(block as ImageBlock).path]!,
      ], rightToLeft: book.rightToLeft);

  final EpubBook book;

  /// The character each page (each image) starts at.
  final List<int> _starts;

  static List<int> _pageStarts(EpubBook book) {
    final starts = <int>[];
    var start = 0;
    for (final chapter in book.chapters) {
      for (final block in chapter.blocks) {
        starts.add(start);
        start += block.length;
      }
    }
    return starts;
  }

  @override
  double fractionOf(int index) =>
      book.length == 0 ? 0 : _starts[index] / book.length;

  /// The page holding the character at [fraction], as an EPUB laid out in
  /// pages finds it: rounded, since a page's own fraction comes back from
  /// the server a hair under its first character.
  @override
  int pageAt(double fraction) {
    final target = (fraction.clamp(0.0, 1.0) * book.length).round();
    var page = 0;
    while (page + 1 < _starts.length && _starts[page + 1] <= target) {
      page++;
    }
    return page;
  }

  @override
  Future<List<TocEntry>> contents() async {
    final length = book.length;
    if (length == 0) return const [];
    return [
      for (final entry in book.toc)
        if (book.offsetOf(entry.target) case final offset?)
          TocEntry(entry.title, offset / length, depth: entry.depth),
    ];
  }
}
