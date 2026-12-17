import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: When I let go of the mouse button
Future<void> iLetGoOfTheMouseButton(WidgetTester tester) async {
  await mouse!.up();
  await tester.pumpAndSettle();
}
