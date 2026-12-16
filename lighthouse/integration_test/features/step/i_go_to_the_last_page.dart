import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app.dart';

/// Usage: And I go to the last page
///
/// Its key, End.
Future<void> iGoToTheLastPage(WidgetTester tester) async {
  await pressKey(tester, LogicalKeyboardKey.end);
  await tester.pump(const Duration(milliseconds: 500));
}
