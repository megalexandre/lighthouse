import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/downloads/data/download_engine.dart';

import 'world.dart';

/// Usage: When {50} percent of {'Test Movie'} has come
Future<void> percentOfHasCome(
  WidgetTester tester,
  num percent,
  String name,
) async {
  final id = movieNamed(name).id;
  final size = app.downloadSource.sizes[id]!;
  app.downloadEngine.say(DownloadProgressed(id, size * percent ~/ 100, size));
  await tester.pumpAndSettle();
}
