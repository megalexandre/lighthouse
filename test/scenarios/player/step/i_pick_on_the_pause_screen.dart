import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Usage: When I pick {'Episode 3'} on the pause screen
///
/// An episode or a chapter, by the name on its card.
Future<void> iPickOnThePauseScreen(WidgetTester tester, String name) async {
  final card = find.ancestor(
    of: find.text(name),
    matching: find.byWidgetPredicate(
      (w) =>
          w is InkWell &&
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('player.pause.'),
    ),
  );
  await tester.tap(card);
  await tester.pumpAndSettle();
}
