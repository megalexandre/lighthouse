import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/core/input_kind.dart';
import 'package:lighthouse/widgets/focus_traversal.dart';
import 'package:material_ui/material_ui.dart';

/// What a walk over a screen with a remote's arrows found ([walkFocus]).
class FocusWalk {
  /// The controls the arrows reached, the first one included.
  final reached = <String>{};

  /// Every control the screen had to focus while it was walked.
  final all = <String>{};

  /// Where an arrow left nothing focused, or the screen itself.
  final lost = <String>[];

  Set<String> get unreached => all.difference(reached);
}

/// Walks the screen as a remote would: from the control the screen opened
/// with the focus on, each arrow from each control reached. Each control is
/// focused again the way the arrows focus one ([revealFocus]), so the page
/// scrolls as it would.
///
/// A control is known by its place on the page, scrolled or not (its
/// center plus how far each list around it is scrolled), so the cards a
/// list builds again are the same ones. Run with animations reduced: a
/// focused card does not grow then.
Future<FocusWalk> walkFocus(WidgetTester tester) async {
  final walk = FocusWalk();
  final start = FocusManager.instance.primaryFocus;
  if (start == null || start is FocusScopeNode) {
    walk.lost.add('nothing focused when the screen opened');
    return walk;
  }
  final scope = start.nearestScope!;
  final queue = <String>[_placeOf(start)];
  walk.reached.add(queue.first);
  const arrows = {
    'up': LogicalKeyboardKey.arrowUp,
    'down': LogicalKeyboardKey.arrowDown,
    'left': LogicalKeyboardKey.arrowLeft,
    'right': LogicalKeyboardKey.arrowRight,
  };
  while (queue.isNotEmpty) {
    final place = queue.removeAt(0);
    for (final MapEntry(key: name, value: arrow) in arrows.entries) {
      final node = await _find(tester, scope, place);
      if (node == null) {
        walk.lost.add('$place could not be found again');
        break;
      }
      revealFocus(node);
      await tester.pumpAndSettle();
      walk.all.addAll(_controls(scope).map(_placeOf));
      // Each arrow on its own: not the way back from the last one.
      FocusTraversalGroup.maybeOf(node.context!)?.invalidateScopeData(scope);
      await tester.sendKeyEvent(arrow, platform: 'android');
      await tester.pumpAndSettle();
      final now = FocusManager.instance.primaryFocus;
      if (now == null || now is FocusScopeNode || now.nearestScope != scope) {
        walk.lost.add(
          '$name from $place: now ${now == null ? null : _labelOf(now)} in '
          '${now?.context == null ? null : ModalRoute.of(now!.context!)}',
        );
        continue;
      }
      final to = _placeOf(now);
      walk.all.addAll(_controls(scope).map(_placeOf));
      if (walk.reached.add(to)) queue.add(to);
    }
  }
  return walk;
}

/// What the arrows may focus in [scope] (on a TV not the screen's back
/// button, which the remote's Back stands for).
Iterable<FocusNode> _controls(FocusScopeNode scope) =>
    scope.traversalDescendants.where((node) {
      if (node is FocusScopeNode) return false;
      final context = node.context;
      final box = context?.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) return false;
      return inputKind(context!) != InputKind.remote ||
          context.findAncestorWidgetOfExactType<BackButton>() == null;
    });

/// Who [node] is: the app's own key nearest to it (a card's, a tab's, the
/// carousel's Play whatever slide it is on), with, in a row, where the row
/// is down the page (an item can be in two rows); its place on the page
/// when it has no key.
String _placeOf(FocusNode node) {
  final context = node.context!;
  final label = _labelOf(node);
  final key = _keyOf(context);
  if (key == null) {
    final at = _onPage(context, node.rect.center);
    return '${label.isEmpty ? '' : '"$label" '}'
        '@${at.dx.round()},${at.dy.round()}';
  }
  final row = Scrollable.maybeOf(context, axis: Axis.horizontal);
  if (row == null) return '$key';
  final box = row.context.findRenderObject()! as RenderBox;
  final at = _onPage(row.context, box.localToGlobal(Offset.zero));
  return '$key in the row at ${at.dy.round()}';
}

/// The nearest key the app gave (a string one) around [context].
Key? _keyOf(BuildContext context) {
  Key? found;
  bool test(Element element) {
    final key = element.widget.key;
    if (key is ValueKey<String>) found = key;
    return found == null;
  }

  if (test(context as Element)) context.visitAncestorElements(test);
  return found;
}

/// [point] (on screen, at [context]) on the page: plus how far each list
/// around it is scrolled.
Offset _onPage(BuildContext context, Offset point) {
  var at = point;
  BuildContext? around = context;
  while (around != null) {
    final scrollable = Scrollable.maybeOf(around);
    if (scrollable == null) break;
    final pixels = scrollable.position.pixels;
    at += scrollable.position.axis == Axis.vertical
        ? Offset(0, pixels)
        : Offset(pixels, 0);
    around = scrollable.context;
  }
  return at;
}

/// Its text or tooltip, to read in a failure.
String _labelOf(FocusNode node) {
  final texts = <String>[];
  void visit(Element element) {
    final widget = element.widget;
    if (widget is RichText) texts.add(widget.text.toPlainText());
    if (widget is Tooltip && widget.message != null) {
      texts.add(widget.message!);
    }
    if (texts.length < 2) element.visitChildren(visit);
  }

  (node.context! as Element).visitChildren(visit);
  if (texts.isEmpty) {
    node.context!.visitAncestorElements((element) {
      final widget = element.widget;
      if (widget is Tooltip && widget.message != null) {
        texts.add(widget.message!);
      }
      return texts.isEmpty && widget is! Scrollable;
    });
  }
  return texts.where((t) => t.trim().isNotEmpty).join(' | ');
}

/// The control at [place], scrolling the page to it when its list has let
/// it go.
Future<FocusNode?> _find(
  WidgetTester tester,
  FocusScopeNode scope,
  String place,
) async {
  FocusNode? there() =>
      _controls(scope).where((node) => _placeOf(node) == place).firstOrNull;
  if (there() case final node?) return node;
  // The place down the page: a row's, or the control's own.
  final y = double.tryParse(place.split(RegExp('[ ,]')).last);
  if (y == null) return null;
  // Only the walked screen's lists: one under it is not the user's to
  // scroll.
  final screen = find.byElementPredicate((e) => e == scope.context);
  for (final scrollable in tester.stateList<ScrollableState>(
    find.descendant(of: screen, matching: find.byType(Scrollable)),
  )) {
    final position = scrollable.position;
    if (position.axis != Axis.vertical) continue;
    position.jumpTo(
      (y - position.viewportDimension / 2).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      ),
    );
  }
  await tester.pumpAndSettle();
  return there();
}
