import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/player/presentation/player_screen.dart';

/// Usage: Then I see the pause screen
Future<void> iSeeThePauseScreen(WidgetTester tester) async {
  expect(find.byKey(PlayerScreen.pauseScreen), findsOneWidget);
}
