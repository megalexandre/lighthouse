import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show TextRange;

/// One place a search found in a book.
@immutable
class SearchHit {
  const SearchHit({
    required this.fraction,
    required this.before,
    required this.match,
    required this.after,
    this.range,
  });

  /// Where it is in the book, from 0 to 1 (see [BookDocument.pageAt]).
  final double fraction;

  /// The words found, as the book has them, and some of the text around
  /// them (cut at a word, with "…" where the text goes on).
  final String before;
  final String match;
  final String after;

  /// The characters found, counted as [BookDocument.fractionAt] does,
  /// when the book can mark them on its pages (an EPUB); null for a PDF.
  final TextRange? range;

  @override
  bool operator ==(Object other) =>
      other is SearchHit &&
      other.fraction == fraction &&
      other.before == before &&
      other.match == match &&
      other.after == after &&
      other.range == range;

  @override
  int get hashCode => Object.hash(fraction, before, match, after, range);

  @override
  String toString() => '$before[$match]$after @ $fraction';
}

/// The most hits one search keeps: past it, a more precise search helps
/// more than a longer list.
const searchLimit = 500;

/// [text] as a search compares it: lower case, Latin letters without
/// their accents ("Ação" → "acao"). One character for each of [text]'s,
/// so a place in one is the same place in the other.
String foldForSearch(String text) {
  final out = List<int>.filled(text.length, 0);
  for (var i = 0; i < text.length; i++) {
    var unit = text.codeUnitAt(i);
    if (unit >= 0x41 && unit <= 0x5A) {
      unit += 0x20;
    } else if (unit >= 0x80) {
      // Lower case one character at a time: a whole string's may change
      // its length ('İ' becomes two), and the places with it.
      final lower = String.fromCharCode(unit).toLowerCase();
      if (lower.length == 1) unit = lower.codeUnitAt(0);
      unit = _folded[unit] ?? unit;
    }
    out[i] = unit;
  }
  return String.fromCharCodes(out);
}

/// Accented lower-case Latin letters (Latin-1 and Latin Extended-A), by
/// the letter without the accent.
final Map<int, int> _folded = () {
  const groups = {
    'a': 'àáâãäåāăą',
    'c': 'çćĉċč',
    'd': 'ď',
    'e': 'èéêëēĕėęě',
    'g': 'ĝğġģ',
    'h': 'ĥ',
    'i': 'ìíîïĩīĭįı',
    'j': 'ĵ',
    'k': 'ķ',
    'l': 'ĺļľŀł',
    'n': 'ñńņňŉ',
    'o': 'òóôõöøōŏő',
    'r': 'ŕŗř',
    's': 'śŝşš',
    't': 'ţťŧ',
    'u': 'ùúûüũūŭůűų',
    'w': 'ŵ',
    'y': 'ýÿŷ',
    'z': 'źżž',
  };
  return {
    for (final MapEntry(:key, :value) in groups.entries)
      for (final unit in value.codeUnits) unit: key.codeUnitAt(0),
  };
}();

/// Where [query] (already folded, see [foldForSearch]) is found in
/// [folded], at most [limit] times, in order.
Iterable<int> matchesIn(String folded, String query, {int? limit}) sync* {
  if (query.isEmpty) return;
  var found = 0;
  var at = folded.indexOf(query);
  while (at >= 0 && (limit == null || found < limit)) {
    yield at;
    found++;
    at = folded.indexOf(query, at + query.length);
  }
}

/// [query] as it is searched for: folded, its spaces made one, trimmed.
String searchQuery(String query) =>
    foldForSearch(query.trim().replaceAll(RegExp(r'\s+'), ' '));

/// The words around [start]..[end] in [text], about [reach] characters each
/// side, cut at a space: what a list of results shows.
({String before, String match, String after}) snippet(
  String text,
  int start,
  int end, {
  int reach = 48,
}) {
  var from = (start - reach).clamp(0, start);
  if (from > 0) {
    final space = text.indexOf(' ', from);
    if (space >= 0 && space < start) from = space + 1;
  }
  var to = (end + reach).clamp(end, text.length);
  if (to < text.length) {
    final space = text.lastIndexOf(' ', to);
    if (space > end) to = space;
  }
  String clean(String s) => s.replaceAll(RegExp(r'\s+'), ' ');
  return (
    before: '${from > 0 ? '…' : ''}${clean(text.substring(from, start))}',
    match: clean(text.substring(start, end)),
    after: '${clean(text.substring(end, to))}${to < text.length ? '…' : ''}',
  );
}
