import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Given {'Test Movie'} is downloaded
Future<void> isDownloaded(WidgetTester tester, String name) async {
  await keep(name, done: true);
}
