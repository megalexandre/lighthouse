import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/search/presentation/search_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Usage: Then the focus is in the search field
Future<void> theFocusIsInTheSearchField(WidgetTester tester) async {
  final field = find.byKey(SearchScreen.field);
  final focused = FocusManager.instance.primaryFocus?.context;
  expect(
    find.descendant(
      of: field,
      matching: find.byElementPredicate((e) => e == focused),
    ),
    findsOneWidget,
  );
}
