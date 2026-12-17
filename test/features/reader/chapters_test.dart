import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/application/chapters.dart';
import 'package:lighthouse/features/reader/data/book_document.dart';

void main() {
  test('the top level of the contents, from 0 to 1 without gaps', () {
    final chapters = chaptersOf(const [
      TocEntry('One', 0.1),
      TocEntry('One, part 2', 0.2, depth: 1),
      TocEntry('Two', 0.5),
      TocEntry('Three', 0.8),
    ]);
    expect(chapters, const [
      // The cover, before the first line of the contents.
      Chapter(null, 0, 0.1),
      Chapter('One', 0.1, 0.5),
      Chapter('Two', 0.5, 0.8),
      Chapter('Three', 0.8, 1),
    ]);
  });

  test('lines out of order, or at the same place, are left out', () {
    final chapters = chaptersOf(const [
      TocEntry('Title page', 0),
      TocEntry('One', 0),
      TocEntry('Two', 0.6),
      TocEntry('Notes', 0.4),
    ]);
    expect(chapters, const [
      Chapter('Title page', 0, 0.6),
      Chapter('Two', 0.6, 1),
    ]);
  });

  test('a book without contents is one stretch', () {
    expect(chaptersOf(const []), const [Chapter(null, 0, 1)]);
  });

  test('the chapter a place is in', () {
    final chapters = chaptersOf(const [
      TocEntry('One', 0.1),
      TocEntry('Two', 0.5),
    ]);
    expect(chapterAt(chapters, 0), 0);
    expect(chapterAt(chapters, 0.1), 1);
    expect(chapterAt(chapters, 0.49), 1);
    expect(chapterAt(chapters, 0.5), 2);
    expect(chapterAt(chapters, 1), 2);
  });

  test('reading time: at least a minute, rounded up', () {
    expect(minutesToRead(0), 1);
    expect(minutesToRead(charactersPerMinute), 1);
    expect(minutesToRead(charactersPerMinute + 1), 2);
  });
}
