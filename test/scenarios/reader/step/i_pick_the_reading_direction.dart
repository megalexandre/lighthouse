import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';

import 'i_close_the_display_settings.dart';

/// Usage: When I pick the {'manga'} reading direction
///
/// In the display settings, which close after: 'manga' (right to left) or
/// 'western'.
Future<void> iPickTheReadingDirection(
  WidgetTester tester,
  String direction,
) async {
  await tester.tap(find.byKey(ReaderScreen.displayButton));
  await tester.pumpAndSettle();
  final choice = find.byKey(
    ReaderScreen.directionChoice(rightToLeft: direction == 'manga'),
  );
  await tester.ensureVisible(choice);
  await tester.pumpAndSettle();
  await tester.tap(choice);
  await tester.pumpAndSettle();
  await iCloseTheDisplaySettings(tester);
}
