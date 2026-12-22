import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/data/quote_sharer.dart';
import 'package:lighthouse/features/reader/presentation/quote_card.dart';

void main() {
  final when = DateTime(2026, 12, 9, 7, 5, 3);

  test('a card is named after its book and the time', () {
    expect(
      quoteFileName('Dom Casmurro', when),
      'Dom Casmurro 2026-12-09 070503.png',
    );
  });

  test('a file name leaves out what file systems refuse', () {
    expect(
      quoteFileName('A/B: "C"?  D*', when),
      'AB C D 2026-12-09 070503.png',
    );
    expect(quoteFileName(' / ', when), 'Lighthouse 2026-12-09 070503.png');
    expect(quoteFileName('x' * 100, when), '${'x' * 60} 2026-12-09 070503.png');
  });

  test('the text is the quote, then its book and authors', () {
    expect(
      quoteText(' Olhos de cigana. ', 'Dom Casmurro', ['Machado de Assis']),
      '“Olhos de cigana.”\n— Dom Casmurro, Machado de Assis',
    );
    expect(quoteText('Olá', 'Livro', []), '“Olá”\n— Livro');
  });
}
