import 'package:flutter_test/flutter_test.dart';
import 'package:jellyfin_test_server/jellyfin_test_server.dart';
import 'package:lighthouse/features/home/presentation/home_screen.dart';
import 'package:lighthouse/features/library/presentation/library_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app.dart';
import 'world.dart' as world;

/// Back to home from wherever the scenario is, as a user would: the back
/// button until there is none.
Future<void> backToHome(WidgetTester tester) async {
  final back = find.byType(BackButton).hitTestable();
  while (back.evaluate().isNotEmpty) {
    await tapOn(tester, back.first);
  }
  await waitFor(tester, find.byKey(HomeScreen.viewsRow));
}

/// Home → [library] → the card of [name], which opens its page. A book
/// library lists its folders, as on disk: the books are in their author's.
Future<void> openFromLibrary(
  WidgetTester tester,
  String library,
  String name,
) async {
  await backToHome(tester);
  final view = find.descendant(
    of: find.byKey(HomeScreen.viewsRow),
    matching: find.text(library),
  );
  await waitFor(tester, view);
  await tapOn(tester, view);
  for (final folder in [if (library == 'Books') Fixtures.testAuthor]) {
    final card = onScreen(LibraryScreen, find.text(folder));
    await waitFor(tester, card);
    await tapOn(tester, card);
  }
  final card = onScreen(LibraryScreen, find.text(name));
  await waitFor(tester, card);
  await tapOn(tester, card);
  world.item = name;
}
