// The quote card's looks, as images with the real faces: checked by eye
// when the card changes (flutter test --update-goldens) and kept from
// changing by accident after that.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/data/highlight.dart';
import 'package:lighthouse/features/reader/presentation/quote_card.dart';
import 'package:lighthouse/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

// Public domain (Machado de Assis).
const dedication =
    'Ao verme que primeiro roeu as frias carnes do meu cadáver dedico como '
    'saudosa lembrança estas memórias póstumas.';
const memorias = 'Memórias Póstumas de Brás Cubas';
const machado = ['Machado de Assis'];
const train =
    'Uma noite destas, vindo da cidade para o Engenho Novo, encontrei no '
    'trem da Central um rapaz aqui do bairro, que eu conheço de vista e de '
    'chapéu. Cumprimentou-me, sentou-se ao pé de mim, falou da lua e dos '
    'ministros, e acabou recitando-me versos.';

Future<void> loadFace(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final file in files) {
    loader.addFont(
      Future.value(
        ByteData.sublistView(File('assets/fonts/$file').readAsBytesSync()),
      ),
    );
  }
  await loader.load();
}

/// A cover: a dark red board with a lighter band, as a book's might be.
ui.Image fakeCover() {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawColor(const Color(0xFF8E2C24), BlendMode.src);
  canvas.drawRect(
    const Rect.fromLTWH(0, 150, 160, 40),
    Paint()..color = const Color(0xFFE8D9B0),
  );
  return recorder.endRecording().toImageSync(160, 240);
}

void main() {
  setUpAll(() async {
    await loadFace('Literata', [
      'Literata-Regular.ttf',
      'Literata-Italic.ttf',
      'Literata-Bold.ttf',
      'Literata-BoldItalic.ttf',
    ]);
    await loadFace('Noto Sans', [
      'NotoSans-Regular.ttf',
      'NotoSans-SemiBold.ttf',
      'NotoSans-Bold.ttf',
      'NotoSans-Italic.ttf',
    ]);
  });

  Future<void> card(WidgetTester tester, String name, QuoteCard card) async {
    tester.view
      ..physicalSize = card.format.size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: const Locale('pt'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Align(
          alignment: Alignment.topLeft,
          child: RepaintBoundary(child: card),
        ),
      ),
    );
    await expectLater(
      find.byType(QuoteCard),
      matchesGoldenFile('goldens/quote_$name.png'),
    );
  }

  testWidgets('paper, with a note', (tester) async {
    await card(
      tester,
      'paper_note',
      const QuoteCard(
        quote: dedication,
        title: memorias,
        authors: machado,
        note: 'Abrir um livro dedicando-o a um verme. Que começo.',
      ),
    );
  });

  testWidgets('night, a red highlight', (tester) async {
    await card(
      tester,
      'night_red',
      const QuoteCard(
        quote: dedication,
        title: memorias,
        authors: machado,
        style: QuoteStyle.night,
        color: HighlightColor.red,
      ),
    );
  });

  testWidgets('marker, a long passage, as a story', (tester) async {
    await card(
      tester,
      'marker_story',
      const QuoteCard(
        quote: train,
        title: 'Dom Casmurro',
        authors: machado,
        style: QuoteStyle.marker,
        format: QuoteFormat.story,
      ),
    );
  });

  testWidgets('cover: its colour and thumbnail, no brand', (tester) async {
    final cover = fakeCover();
    await tester.runAsync(() => measureCoverTint(cover));
    await card(
      tester,
      'cover',
      QuoteCard(
        quote: 'Olhos de cigana oblíqua e dissimulada.',
        title: 'Dom Casmurro',
        authors: machado,
        style: QuoteStyle.cover,
        cover: cover,
        brand: false,
      ),
    );
  });

  testWidgets('a passage past the longest is cut at a word', (tester) async {
    final long = List.filled(40, train).join(' ');
    final cut = QuoteCard.shortened(long);
    expect(cut.length, lessThanOrEqualTo(QuoteCard.longest + 1));
    expect(cut, endsWith('…'));
    expect(cut, isNot(contains('  ')));
    await card(
      tester,
      'too_long',
      QuoteCard(quote: long, title: 'Dom Casmurro', authors: machado),
    );
  });
}
