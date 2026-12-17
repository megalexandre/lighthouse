import 'package:flutter/painting.dart' show TextRange;
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/application/reader_controller.dart';
import 'package:lighthouse/features/reader/data/epub/epub_book.dart';
import 'package:lighthouse/features/reader/data/epub/epub_document.dart';
import 'package:lighthouse/features/reader/data/highlight.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';

import 'world.dart';

/// Usage: And another device highlights {'first'} {'blue'}
///
/// [word]'s first occurrence in the open book, saved on the server by
/// another device: this one finds it at its next sync.
Future<void> anotherDeviceHighlights(
  WidgetTester tester,
  String word,
  String color,
) async {
  final itemId = tester.widget<ReaderScreen>(find.byType(ReaderScreen)).itemId;
  final document =
      app
              .containerOf(tester)
              .read(readerControllerProvider(itemId))
              .value!
              .document
          as EpubBookDocument;
  final text = [
    for (final chapter in document.book.chapters)
      for (final block in chapter.blocks)
        block is TextBlock ? block.text : ' ' * block.length,
  ].join();
  final start = text.indexOf(word);
  expect(start, isNot(-1), reason: '"$word" is not in the book');
  final range = TextRange(start: start, end: start + word.length);
  app.books.remoteHighlightsOf[itemId] = [
    Highlight(
      id: 'from-another-device',
      start: range.start,
      end: range.end,
      color: HighlightColor.values.byName(color),
      text: document.textOf(range),
      created: DateTime.utc(2026),
    ),
  ];
}
