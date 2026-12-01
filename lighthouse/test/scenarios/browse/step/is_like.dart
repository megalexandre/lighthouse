import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Given {'HEVC Movie'} is like {'Test Movie'}
///
/// The server lists it as similar (to that one, as the fake has a single
/// list).
Future<void> isLike(WidgetTester tester, String name, String other) async {
  app.library.similarItems = [...app.library.similarItems, itemNamed(name)];
}
