import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Given the server just got the Lighthouse plugin
///
/// Not found there before; it answers at the next sync.
Future<void> theServerJustGotTheLighthousePlugin(WidgetTester tester) async {
  app.books
    ..annotationsKept = false
    ..pluginAnswers = true;
}
