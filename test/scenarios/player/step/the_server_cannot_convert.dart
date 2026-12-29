import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: And the server cannot convert
Future<void> theServerCannotConvert(WidgetTester tester) async {
  app.playback.converts = false;
}
