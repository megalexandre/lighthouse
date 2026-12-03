import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Given the server is away, after the Lighthouse plugin was found
///
/// Remembered from an earlier sync; the next one gets no answer.
Future<void> theServerIsAwayAfterTheLighthousePluginWasFound(
  WidgetTester tester,
) async {
  app.books
    ..annotationsKept = true
    ..pluginAnswers = null;
}
