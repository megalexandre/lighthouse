import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/player/presentation/osd/settings_menu.dart';
import 'package:lighthouse/features/player/presentation/player_screen.dart';

/// Usage: When I pick the quality {'4 Mbps'} in the settings panel
Future<void> iPickTheQualityInTheSettingsPanel(
  WidgetTester tester,
  String quality,
) async {
  await tester.tap(find.byKey(PlayerScreen.settingsButton));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(SettingsMenu.qualityRow));
  await tester.pumpAndSettle();
  final row = find.text(quality);
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}
