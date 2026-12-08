import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/widgets/focus_traversal.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // The player's controls: play, then previous beside it, and the seek bar
  // right under play (touching it), starting before play ends, as a TV's
  // font lays it out.
  testWidgets('right goes to the control in line, not to one that only '
      'touches', (tester) async {
    final play = FocusNode(debugLabel: 'play');
    final previous = FocusNode(debugLabel: 'previous');
    final seekBar = FocusNode(debugLabel: 'seek bar');
    addTearDown(play.dispose);
    addTearDown(previous.dispose);
    addTearDown(seekBar.dispose);
    Widget box(FocusNode node, Rect rect) => Positioned.fromRect(
      rect: rect,
      child: Focus(focusNode: node, child: const SizedBox.expand()),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: AppFocusTraversal(
          child: Stack(
            children: [
              box(play, const Rect.fromLTRB(72, 433, 124, 485)),
              box(previous, const Rect.fromLTRB(130, 437, 174, 481)),
              box(seekBar, const Rect.fromLTRB(117, 485, 792, 509)),
            ],
          ),
        ),
      ),
    );
    play.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(previous.hasPrimaryFocus, isTrue);
    // Down still reaches the seek bar.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(seekBar.hasPrimaryFocus, isTrue);
  });
}
