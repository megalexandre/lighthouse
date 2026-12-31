import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/downloads/presentation/download_button.dart';

/// Usage: Then the download button says {'In queue'}
///
/// On an item's page.
Future<void> theDownloadButtonSays(WidgetTester tester, String text) async {
  expect(
    find.descendant(
      of: find.byKey(DownloadButton.button),
      matching: find.text(text),
    ),
    findsOneWidget,
  );
}
