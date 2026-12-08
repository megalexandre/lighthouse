import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// No text or icon is under what the system covers: the status bar, a
/// notch, the gesture bar; or under [margin] instead (a TV's overscan,
/// which the system does not report). What scrolls may pass under the
/// bottom edge, and a row may run off the right one (what is scrolled out
/// of the window is not checked).
void expectClearOfSystem(WidgetTester tester, {EdgeInsets? margin}) {
  final view = tester.view;
  final window = Offset.zero & view.physicalSize / view.devicePixelRatio;
  final covered = margin ?? _systemPadding(view);
  final safe = Rect.fromLTRB(
    covered.left,
    covered.top,
    window.width - covered.right,
    window.height - covered.bottom,
  );
  final under = <String>[];
  for (final element in find.byType(RichText).evaluate()) {
    final box = element.renderObject! as RenderBox;
    if (!box.hasSize || box.size.isEmpty) continue;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    if (!rect.overlaps(window)) continue;
    final scrolls = Scrollable.maybeOf(element) != null;
    final clear =
        rect.left >= safe.left - 0.5 &&
        rect.top >= safe.top - 0.5 &&
        (rect.right <= safe.right + 0.5 || rect.right > window.right) &&
        (scrolls || rect.bottom <= safe.bottom + 0.5);
    if (!clear) {
      final text = (element.widget as RichText).text.toPlainText();
      under.add('"$text" at $rect');
    }
  }
  expect(under, isEmpty, reason: 'safe area: $safe');
}

/// What the test's view says the system covers, in logical pixels.
EdgeInsets _systemPadding(TestFlutterView view) => EdgeInsets.fromLTRB(
  view.padding.left / view.devicePixelRatio,
  view.padding.top / view.devicePixelRatio,
  view.padding.right / view.devicePixelRatio,
  view.padding.bottom / view.devicePixelRatio,
);
