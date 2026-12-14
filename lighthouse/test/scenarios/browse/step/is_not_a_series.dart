import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/library/presentation/item_card.dart';

import 'world.dart';

/// Usage: And {'Test Comic'} is not a series
///
/// Its card has one cover and no series mark.
Future<void> isNotASeries(WidgetTester tester, String name) async {
  expect(
    find.descendant(
      of: cardOf(name),
      matching: find.byKey(ItemCard.seriesMark),
    ),
    findsNothing,
  );
}
