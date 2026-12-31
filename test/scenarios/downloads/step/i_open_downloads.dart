import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/router.dart';

import 'world.dart';

/// Usage: When I open Downloads
Future<void> iOpenDownloads(WidgetTester tester) async {
  await app.open(tester, Routes.downloads);
}
