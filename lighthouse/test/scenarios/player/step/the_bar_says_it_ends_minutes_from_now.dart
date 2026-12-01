import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/player/presentation/player_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Usage: Then the bar says it ends {10} minutes from now
///
/// "Ends at 9:52 PM", in the app's clock format; the minute before is
/// fine too, should the clock turn over between the two.
Future<void> theBarSaysItEndsMinutesFromNow(
  WidgetTester tester,
  num minutes,
) async {
  final finder = find.byKey(PlayerScreen.endsAtText);
  final context = tester.element(finder);
  final end = DateTime.now().add(Duration(minutes: minutes.toInt()));
  String at(DateTime t) =>
      'Ends at ${TimeOfDay.fromDateTime(t).format(context)}';
  expect(
    tester.widget<Text>(finder).data,
    anyOf(at(end), at(end.subtract(const Duration(minutes: 1)))),
  );
}
