import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/library/presentation/card_popover.dart';

/// Usage: When I tap Undo
///
/// In the snack bar after a video left Continue watching.
Future<void> iTapUndo(WidgetTester tester) async {
  await tester.tap(find.byKey(CardPopover.undoButton));
  await tester.pumpAndSettle();
}
