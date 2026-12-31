import 'package:flutter_test/flutter_test.dart';

/// Usage: When I tap {'Show password'}
///
/// The button with that tooltip.
Future<void> iTap(WidgetTester tester, String tooltip) async {
  await tester.tap(find.byTooltip(tooltip));
  await tester.pumpAndSettle();
}
