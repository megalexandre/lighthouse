import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/home/presentation/floating_top_bar.dart';
import 'package:lighthouse/features/library/presentation/library_screen.dart';

import 'world.dart';

/// Usage: Then the first library under More is open
///
/// The one an earlier step found there, under the bar; More shows its
/// name.
Future<void> theFirstLibraryUnderMoreIsOpen(WidgetTester tester) async {
  final name = firstUnderMore!;
  expect(find.byType(LibraryScreen), findsOneWidget);
  expect(
    tester.widget<FloatingTopBar>(find.byType(FloatingTopBar)).activeView,
    itemNamed(name).id,
  );
  expect(
    find.descendant(
      of: find.byKey(FloatingTopBar.moreTab),
      matching: find.text(name),
    ),
    findsOneWidget,
  );
}
