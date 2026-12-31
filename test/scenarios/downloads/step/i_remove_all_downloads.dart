import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/downloads/presentation/downloads_screen.dart';

/// Usage: When I remove all downloads
///
/// The button on the Downloads screen, and yes to its question.
Future<void> iRemoveAllDownloads(WidgetTester tester) async {
  await tester.tap(find.byKey(DownloadsScreen.removeAllButton));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(DownloadsScreen.confirmRemoveAll));
  await tester.pumpAndSettle();
}
