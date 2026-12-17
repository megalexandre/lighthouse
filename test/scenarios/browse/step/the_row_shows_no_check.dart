import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/library/presentation/item_card.dart';

import 'world.dart';

/// Usage: And the {'Continue watching'} row shows no check
///
/// No card in it is marked watched.
Future<void> theRowShowsNoCheck(WidgetTester tester, String title) async {
  expect(
    find.descendant(of: row(title), matching: find.byKey(ItemCard.watchedMark)),
    findsNothing,
  );
}
