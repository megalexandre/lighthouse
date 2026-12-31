import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/downloads/data/download.dart';
import 'package:lighthouse/features/downloads/data/download_engine.dart';

import 'world.dart';

/// Usage: And the server refuses {'Test Movie'}
///
/// The file, while the engine asks for it.
Future<void> theServerRefuses(WidgetTester tester, String name) async {
  final id = movieNamed(name).id;
  app.downloadEngine
    ..requests.remove(id)
    ..say(DownloadFailed(id, DownloadProblem.refused));
  await tester.pumpAndSettle();
}
