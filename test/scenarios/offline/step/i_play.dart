import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/item/presentation/item_screen.dart';
import 'package:lighthouse/features/player/presentation/player_screen.dart';
import 'package:lighthouse/router.dart';

import 'world.dart';

/// Usage: And I play {'Episode 1'}
///
/// Play, on its page.
Future<void> iPlay(WidgetTester tester, String name) async {
  final page = Routes.item(itemNamed(name).id);
  await goTo(tester, page);
  await tester.tap(find.byKey(ItemScreen.playButton));
  await tester.pumpAndSettle();
  expect(find.byType(PlayerScreen), findsOneWidget);
}
