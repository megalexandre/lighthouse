import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Then {'Test Movie'} is being downloaded
///
/// The engine has it to bring, and the user's list has it as wanted.
Future<void> isBeingDownloaded(WidgetTester tester, String name) async {
  final id = movieNamed(name).id;
  expect(app.downloadEngine.requests.keys, contains(id));
  expect(app.downloads.saved[id]!['stage'], 'queued');
}
