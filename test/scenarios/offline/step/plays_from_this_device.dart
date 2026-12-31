import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Then {'Episode 3'} plays from this device
Future<void> playsFromThisDevice(WidgetTester tester, String name) async {
  final url = app.engine.openedUrl!;
  expect(url.scheme, 'file');
  expect(url.path, contains(itemNamed(name).id));
}
