import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/item/presentation/item_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app.dart';

/// Usage: When I open the details of episode {2}
///
/// The info button on its line on the season's page ("2. ..."): a tap on
/// the line plays it.
Future<void> iOpenTheDetailsOfEpisode(WidgetTester tester, num number) async {
  final line = onScreen(ItemScreen, find.textContaining('$number. '));
  await waitFor(tester, line);
  final info = find.descendant(
    of: find.ancestor(
      of: line.first,
      matching: find.byWidgetPredicate(
        (w) => switch (w.key) {
          ValueKey<String>(:final value) => value.startsWith('episode.'),
          _ => false,
        },
      ),
    ),
    matching: find.byIcon(Icons.info_outline),
  );
  await tapOn(tester, info);
}
