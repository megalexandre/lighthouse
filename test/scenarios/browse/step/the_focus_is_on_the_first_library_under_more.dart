import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/remote.dart';
import 'world.dart' as world;

/// Usage: Then the focus is on the first library under More
///
/// Its menu open; the step keeps which library that is.
Future<void> theFocusIsOnTheFirstLibraryUnderMore(WidgetTester tester) async {
  final first = tester
      .widgetList<MenuItemButton>(find.byType(MenuItemButton))
      .firstWhere(
        (b) => switch (b.key) {
          ValueKey<String>(:final value) => value.startsWith('topBar.more.'),
          _ => false,
        },
      );
  final label = (first.child! as Text).data!;
  expect(focusedLabels(), contains(label));
  world.firstUnderMore = label;
}
