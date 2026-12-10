import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/home/presentation/floating_top_bar.dart';
import 'package:material_ui/material_ui.dart';

/// Usage: When I put the focus on More
///
/// As the arrows would, along the top bar.
Future<void> iPutTheFocusOnMore(WidgetTester tester) async {
  final label = find.descendant(
    of: find.byKey(FloatingTopBar.moreTab),
    matching: find.byType(Text),
  );
  // From inside the button: the button's own node.
  Focus.of(tester.element(label)).requestFocus();
  await tester.pumpAndSettle();
}
