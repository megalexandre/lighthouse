import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Given {'Test Movie'} is on its way
///
/// Asked for in an earlier run of the app.
Future<void> isOnItsWay(WidgetTester tester, String name) async {
  await keep(name, done: false);
}
