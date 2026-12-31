import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/downloads/presentation/downloads_screen.dart';
import 'package:lighthouse/features/home/presentation/home_screen.dart';

import '../../support/app.dart';

/// Usage: And I open Downloads
///
/// The button for it in home's top bar.
Future<void> iOpenDownloads(WidgetTester tester) async {
  final button = find.byKey(HomeScreen.downloadsButton);
  await waitFor(tester, button);
  await tapOn(tester, button);
  await waitFor(tester, find.byType(DownloadsScreen));
}
