import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/data/book_document.dart';
import 'package:lighthouse/features/reader/data/book_source.dart';
import 'package:lighthouse/features/reader/data/epub/epub_book.dart';
import 'package:lighthouse/features/reader/data/epub/epub_document.dart';
import 'package:lighthouse/features/reader/data/epub/epub_layout.dart';
import 'package:lighthouse/features/reader/data/search.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/epub.dart';
import '../../support/fakes.dart';

void main() {
  test('folding: lower case, no accents, the same length', () {
    const text = 'Ação, CORAÇÃO e Über-Ölçü; İstanbul';
    final folded = foldForSearch(text);
    expect(folded, 'acao, coracao e uber-olcu; istanbul');
    expect(folded.length, text.length);
  });

  test('a query: folded, spaces made one, trimmed', () {
    expect(searchQuery('  Engenho   NOVO '), 'engenho novo');
  });

  test('every match in order, up to a limit', () {
    expect(matchesIn('a ba ba b', 'ba').toList(), [2, 5]);
    expect(matchesIn('aaaa', 'aa').toList(), [0, 2]);
    expect(matchesIn('a ba ba b', 'ba', limit: 1).toList(), [2]);
    expect(matchesIn('abc', '').toList(), isEmpty);
  });

  test('a snippet: whole words around the match, … where text goes on', () {
    const text =
        'Uma noite destas, vindo da cidade para o Engenho Novo, '
        'encontrei no trem da Central um rapaz aqui do bairro.';
    final start = text.indexOf('Engenho');
    final cut = snippet(text, start, start + 'Engenho Novo'.length, reach: 20);
    expect(cut.match, 'Engenho Novo');
    expect(cut.before, '…da cidade para o ');
    expect(cut.after, ', encontrei no trem…');
  });

  test('an EPUB: each match with its place, words around it, and its '
      'characters', () async {
    final doc = EpubBookDocument(
      EpubBook.read(
        buildEpub([
          '<h1>One</h1><p>A coração beats.</p>',
          '<h1>Two</h1><p>Another CORACAO, and one more coração.</p>',
        ]),
      ),
    );
    addTearDown(doc.dispose);
    expect(doc.searchable, isTrue);
    final hits = await doc.search('Coração');
    expect(hits.map((h) => h.match), ['coração', 'CORACAO', 'coração']);
    expect(hits.map((h) => doc.textOf(h.range!)), [
      'coração',
      'CORACAO',
      'coração',
    ]);
    expect(hits.first.before, 'A ');
    expect(hits.first.after, ' beats.');
    // In the book's order, and in the second chapter past the first.
    expect(hits[1].fraction, greaterThan(hits[0].fraction));
    doc.layout(const Size(400, 600), const EpubTypography());
    expect(doc.pageAt(hits[1].fraction), 1);
    expect(await doc.search('   '), isEmpty);
    expect(await doc.search('nowhere'), isEmpty);
  });

  test('a comic has no words to search', () async {
    final doc = await openBook(
      BookFile(FakeBookRepository.files['book-comic']!),
    );
    addTearDown(doc.dispose);
    expect(doc.searchable, isFalse);
    expect(await doc.search('page'), isEmpty);
  });
}
