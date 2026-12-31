import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/downloads/presentation/download_button.dart';

/// Usage: When I tap the download button
///
/// On an item's page.
Future<void> iTapTheDownloadButton(WidgetTester tester) async {
  await tester.tap(find.byKey(DownloadButton.button));
  await tester.pumpAndSettle();
}
