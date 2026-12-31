import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Usage: Then a message says there is no room
Future<void> aMessageSaysThereIsNoRoom(WidgetTester tester) async {
  expect(
    find.descendant(
      of: find.byType(SnackBar),
      matching: find.textContaining('Not enough space'),
    ),
    findsOneWidget,
  );
}
