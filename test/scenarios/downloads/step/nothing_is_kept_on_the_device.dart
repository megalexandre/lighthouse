import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Then nothing is kept on the device
Future<void> nothingIsKeptOnTheDevice(WidgetTester tester) async {
  expect(app.downloads.saved, isEmpty);
  expect(app.downloads.files, isEmpty);
}
