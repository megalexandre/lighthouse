import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/player/presentation/osd/settings_menu.dart';
import 'package:lighthouse/features/player/presentation/player_screen.dart';

/// Usage: And the player offers no quality
///
/// In its settings panel: the file is as it is.
Future<void> thePlayerOffersNoQuality(WidgetTester tester) async {
  await tester.tap(find.byKey(PlayerScreen.settingsButton));
  await tester.pumpAndSettle();
  expect(find.byType(SettingsMenu), findsOneWidget);
  expect(find.byKey(SettingsMenu.qualityRow), findsNothing);
}
