import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Given the server does not let me download
Future<void> theServerDoesNotLetMeDownload(WidgetTester tester) async {
  app.downloadSource.allows = false;
}
