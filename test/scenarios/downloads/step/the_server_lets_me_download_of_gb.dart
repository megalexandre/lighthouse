import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: And the server lets me download {'Test Movie'}, of {2} GB
Future<void> theServerLetsMeDownloadOfGb(
  WidgetTester tester,
  String name,
  num gigabytes,
) async {
  letDownload(name, bytes(gigabytes));
}
