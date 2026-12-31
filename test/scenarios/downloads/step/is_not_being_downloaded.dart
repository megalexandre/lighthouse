import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: And {'Episode 1'} is not being downloaded
Future<void> isNotBeingDownloaded(WidgetTester tester, String name) async {
  final id = movieNamed(name).id;
  expect(app.downloadEngine.requests.keys, isNot(contains(id)));
}
