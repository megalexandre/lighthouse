import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'i_read.dart';

/// Usage: When I read {'book-epub'} past its cover
///
/// Opens the book (on its cover) and turns to the first chapter.
Future<void> iReadPastItsCover(WidgetTester tester, String itemId) async {
  await iRead(tester, itemId);
  await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
  await tester.pumpAndSettle();
}
