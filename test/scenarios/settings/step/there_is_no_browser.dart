import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Given there is no browser
Future<void> thereIsNoBrowser(WidgetTester tester) async {
  app.hasBrowser = false;
}
