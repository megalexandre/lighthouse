import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/downloads/presentation/downloads_screen.dart';

import '../../support/app.dart';

/// Usage: When I remove all downloads
Future<void> iRemoveAllDownloads(WidgetTester tester) async {
  await tapOn(tester, find.byKey(DownloadsScreen.removeAllButton));
  await tapOn(tester, find.byKey(DownloadsScreen.confirmRemoveAll));
}
