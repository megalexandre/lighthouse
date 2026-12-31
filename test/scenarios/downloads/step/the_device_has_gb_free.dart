import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Given the device has {1} GB free
Future<void> theDeviceHasGbFree(WidgetTester tester, num gigabytes) async {
  app.downloads.free = bytes(gigabytes);
}
