import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Then nothing is being downloaded
Future<void> nothingIsBeingDownloaded(WidgetTester tester) async {
  expect(app.downloadEngine.requests, isEmpty);
}
