import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Given the server has lost the Lighthouse plugin
///
/// Found there before; it answers 404 at the next sync.
Future<void> theServerHasLostTheLighthousePlugin(WidgetTester tester) async {
  app.books
    ..annotationsKept = true
    ..pluginAnswers = false;
}
