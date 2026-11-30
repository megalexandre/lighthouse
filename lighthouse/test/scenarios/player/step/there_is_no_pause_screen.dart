import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/player/presentation/player_screen.dart';

/// Usage: Then there is no pause screen
Future<void> thereIsNoPauseScreen(WidgetTester tester) async {
  expect(find.byKey(PlayerScreen.pauseScreen), findsNothing);
}
