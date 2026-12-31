import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/item/presentation/item_screen.dart';
import 'package:lighthouse/features/player/presentation/player_screen.dart';

/// Usage: And I play it
///
/// Play, on its page.
Future<void> iPlayIt(WidgetTester tester) async {
  await tester.tap(find.byKey(ItemScreen.playButton));
  await tester.pumpAndSettle();
  expect(find.byType(PlayerScreen), findsOneWidget);
}
