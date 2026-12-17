import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/item/presentation/item_screen.dart';

import 'world.dart';

/// Usage: When I pick the season {'Season 2'}
///
/// Its chip on the series' page.
Future<void> iPickTheSeason(WidgetTester tester, String name) async {
  await tester.tap(find.byKey(ItemScreen.seasonKey(itemNamed(name).id)));
  await tester.pumpAndSettle();
}
