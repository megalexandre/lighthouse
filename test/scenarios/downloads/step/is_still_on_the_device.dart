import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Then {'Test Movie'} is still on the device
Future<void> isStillOnTheDevice(WidgetTester tester, String name) async {
  final id = movieNamed(name).id;
  expect(app.downloads.saved.keys, contains(id));
  expect(app.downloads.files.keys, contains(startsWith('$id/')));
}
