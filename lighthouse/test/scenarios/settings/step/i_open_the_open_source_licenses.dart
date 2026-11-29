import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/core/licenses.dart';
import 'package:lighthouse/features/settings/presentation/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Usage: When I open the open source licenses
///
/// Settings → About; with the licenses main() adds (TestApp has no main).
Future<void> iOpenTheOpenSourceLicenses(WidgetTester tester) async {
  registerBundledLicenses(rootBundle);
  final button = find.byKey(SettingsScreen.licensesButton);
  await tester.ensureVisible(button);
  await tester.tap(button);
  // Not pumpAndSettle: the page spins while it reads the licenses, which
  // takes real time (the steps that read it wait for it).
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  expect(find.byType(LicensePage), findsOneWidget);
}
