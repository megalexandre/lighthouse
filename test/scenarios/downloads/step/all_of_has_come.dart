import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: When all of {'Test Movie'} has come
Future<void> allOfHasCome(WidgetTester tester, String name) async {
  final id = movieNamed(name).id;
  app.downloadEngine.finish(id, app.downloadSource.sizes[id]!);
  await tester.pumpAndSettle();
}
