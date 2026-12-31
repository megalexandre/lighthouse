import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/settings/presentation/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Usage: Then the Wi-Fi switch is there: {true}
Future<void> theWifiSwitchIsThere(WidgetTester tester, bool there) async {
  // Just under the switch, which the scrolling may leave above the screen.
  await tester.scrollUntilVisible(
    find.byKey(SettingsScreen.downloadsButton),
    100,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  expect(
    find.byKey(SettingsScreen.wifiOnlySwitch, skipOffstage: false),
    there ? findsOneWidget : findsNothing,
  );
}
