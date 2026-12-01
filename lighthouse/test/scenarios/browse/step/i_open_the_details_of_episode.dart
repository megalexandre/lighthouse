import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/item/presentation/item_screen.dart';

import 'world.dart';

/// Usage: When I open the details of episode {'Episode 2'}
///
/// The info button on its row in the season: a tap on the row plays it.
Future<void> iOpenTheDetailsOfEpisode(WidgetTester tester, String name) async {
  await tester.tap(find.byKey(ItemScreen.episodeInfoKey(itemNamed(name).id)));
  await tester.pumpAndSettle();
}
