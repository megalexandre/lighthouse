import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/library/presentation/item_card.dart';

import 'world.dart';

/// Usage: Then {'Test Series'} is a series of {3} books
///
/// Its card: two covers stacked, the series mark, and how many books.
Future<void> isASeriesOfBooks(
  WidgetTester tester,
  String name,
  num count,
) async {
  final card = cardOf(name);
  for (final key in [ItemCard.seriesMark, ItemCard.seriesBack]) {
    expect(
      find.descendant(of: card, matching: find.byKey(key)),
      findsOneWidget,
    );
  }
  expect(
    find.descendant(of: card, matching: find.text('$count volumes')),
    findsOneWidget,
  );
}
