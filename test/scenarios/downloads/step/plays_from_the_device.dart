import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Then {'Test Movie'} plays from the device
Future<void> playsFromTheDevice(WidgetTester tester, String name) async {
  final url = app.engine.openedUrl!;
  expect(url.scheme, 'file');
  expect(url.path, contains(movieNamed(name).id));
}
