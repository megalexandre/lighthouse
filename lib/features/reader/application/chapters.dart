import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../data/book_document.dart';

/// A stretch of the book from [start] to [end] (fractions of it): one
/// segment of the reader's ruler.
@immutable
class Chapter {
  const Chapter(this.title, this.start, this.end);

  /// Null for what comes before the first line of the contents (a cover,
  /// a preface the contents leave out), and for a book without contents.
  final String? title;
  final double start;
  final double end;

  @override
  bool operator ==(Object other) =>
      other is Chapter &&
      other.title == title &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(title, start, end);

  @override
  String toString() => '$title [$start, $end)';
}

/// The book cut at the top level of its [contents], from 0 to 1 without
/// gaps. Lines out of the book's order are left out, as is a line where
/// the one before starts too.
List<Chapter> chaptersOf(List<TocEntry> contents) {
  final starts = <(double, String)>[];
  for (final entry in contents) {
    if (entry.depth != 0) continue;
    final at = entry.fraction.clamp(0.0, 1.0);
    if (starts.isNotEmpty && at <= starts.last.$1) continue;
    starts.add((at, entry.title));
  }
  if (starts.isEmpty) return const [Chapter(null, 0, 1)];
  return [
    if (starts.first.$1 > 0) Chapter(null, 0, starts.first.$1),
    for (var i = 0; i < starts.length; i++)
      Chapter(
        starts[i].$2,
        starts[i].$1,
        i + 1 < starts.length ? starts[i + 1].$1 : 1,
      ),
  ];
}

/// The chapter [fraction] is in.
int chapterAt(List<Chapter> chapters, double fraction) =>
    math.max(0, chapters.lastIndexWhere((c) => c.start <= fraction));

/// How many characters a reader gets through in a minute: about 200 words
/// of five letters and a space, a common pace for a novel.
const charactersPerMinute = 1200;

/// Minutes to read [characters], at least one.
int minutesToRead(int characters) =>
    math.max(1, (characters / charactersPerMinute).ceil());
