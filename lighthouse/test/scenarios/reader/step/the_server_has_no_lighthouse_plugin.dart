import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Given the server has no Lighthouse plugin
///
/// Never found there, and it answers 404.
Future<void> theServerHasNoLighthousePlugin(WidgetTester tester) async {
  app.books
    ..annotationsKept = false
    ..pluginAnswers = false;
}
