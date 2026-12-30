import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/settings/presentation/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Usage: When I open the privacy policy
///
/// Settings → About, scrolled to: a TV's screen does not reach it.
Future<void> iOpenThePrivacyPolicy(WidgetTester tester) async {
  final button = find.byKey(SettingsScreen.privacyButton);
  await tester.scrollUntilVisible(
    button,
    200,
    scrollable: find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}
