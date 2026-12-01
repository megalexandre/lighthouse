import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/item/presentation/item_screen.dart';

import 'world.dart';

/// Usage: Then the episode {'Episode 2'} is marked as next
///
/// The only one with the mark, on its row.
Future<void> theEpisodeIsMarkedAsNext(WidgetTester tester, String name) async {
  expect(find.byKey(ItemScreen.nextBadge), findsOneWidget);
  expect(
    find.descendant(
      of: find.byKey(ItemScreen.episodeKey(itemNamed(name).id)),
      matching: find.byKey(ItemScreen.nextBadge),
    ),
    findsOneWidget,
  );
}
