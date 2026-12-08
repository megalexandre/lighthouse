import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/input_kind.dart';
import '../core/window_size.dart';
import 'remote_input.dart';

/// How the arrows move the focus, in the whole app (a TV's remote, a
/// keyboard): Flutter's geometric search, with what a TV needs on top.
///
/// - Inside a [FocusLane] the arrows along it stay in it: ← → at a row's
///   last card stop there instead of jumping to another row or to the top
///   bar.
/// - ← → never leave the scrolling area they start in (a page, the top bar
///   over it).
/// - Going back the way it came returns where it was: ↓ then ↑ lands on the
///   card it left, not on the nearest one.
/// - What gets the focus is scrolled into view clear of what covers the
///   page ([CoveredTop], the system's insets, a TV's overscan) and of the
///   page's margins ([revealFocus]).
/// - On a TV the arrows pass the screen's back button by: the remote has
///   its own Back.
///
/// Tab and Shift+Tab keep the reading order.
class AppTraversalPolicy extends ReadingOrderTraversalPolicy {
  AppTraversalPolicy() : super(requestFocusCallback: revealFocus);

  final _last = _Move();

  /// Flutter calls this when the focus moves some other way (a click, a
  /// new route): the way back is forgotten.
  @override
  void invalidateScopeData(FocusScopeNode node) {
    super.invalidateScopeData(node);
    _last
      ..from = null
      ..to = null
      ..direction = null;
  }

  @override
  bool inDirection(FocusNode currentNode, TraversalDirection direction) {
    final scope = currentNode.nearestScope;
    final focused = scope?.focusedChild;
    if (scope == null || focused == null || !_placed(focused)) {
      return super.inDirection(currentNode, direction);
    }
    final remote = inputKind(focused.context!) == InputKind.remote;
    final candidates = [
      for (final node in scope.traversalDescendants)
        if (node != focused &&
            node is! FocusScopeNode &&
            _placed(node) &&
            !(remote && _isBackButton(node)))
          node,
    ];
    final found =
        _back(focused, direction, candidates) ??
        _next(focused, direction, candidates);
    if (found == null) return false;
    _last
      ..from = focused
      ..to = found
      ..direction = direction;
    requestFocusCallback(found);
    return true;
  }

  FocusNode? _back(
    FocusNode focused,
    TraversalDirection direction,
    List<FocusNode> candidates,
  ) {
    final last = _last.direction;
    if (focused != _last.to || last == null) return null;
    if (direction != _opposite(last)) return null;
    final from = _last.from;
    return from != null && candidates.contains(from) ? from : null;
  }

  static FocusNode? _next(
    FocusNode focused,
    TraversalDirection direction,
    List<FocusNode> candidates,
  ) {
    final along = _axisOf(direction);
    final lane = FocusLane._of(focused, along);
    var pool = candidates;
    if (lane != null) {
      pool = [
        for (final node in candidates)
          if (node.ancestors.contains(lane)) node,
      ];
    } else if (along == Axis.horizontal) {
      final area = _scrollableOf(focused, Axis.vertical);
      pool = [
        for (final node in candidates)
          if (_scrollableOf(node, Axis.vertical) == area) node,
      ];
    } else {
      // Up and down: the same page first, as Flutter does.
      final area = _scrollableOf(focused, Axis.vertical);
      final same = [
        for (final node in candidates)
          if (_scrollableOf(node, Axis.vertical) == area &&
              _ahead(focused.rect, node.rect, direction))
            node,
      ];
      if (same.isNotEmpty) pool = same;
    }
    final from = focused.rect;
    final ahead = [
      for (final node in pool)
        if (_ahead(from, node.rect, direction)) node,
    ];
    if (ahead.isEmpty) return null;
    // Those in line with it (overlapping across the way it moves) first,
    // the nearest of them; else the nearest at all. Only touching is not in
    // line: the player's seek bar right under its play button, starting
    // before that button ends, would win → over the next button.
    final inLine = [
      for (final node in ahead)
        if (_overlaps(from, node.rect, along)) node,
    ];
    double cost(FocusNode node) {
      final to = node.rect;
      return _along(from, to, direction) + 2 * _across(from, to, along);
    }

    final pick = inLine.isNotEmpty ? inLine : ahead;
    return pick.reduce((a, b) => cost(b) < cost(a) ? b : a);
  }

  static bool _isBackButton(FocusNode node) =>
      node.context?.findAncestorWidgetOfExactType<BackButton>() != null;

  static bool _placed(FocusNode node) {
    final box = node.context?.findRenderObject();
    return box is RenderBox && box.attached && box.hasSize;
  }

  static Axis _axisOf(TraversalDirection direction) => switch (direction) {
    TraversalDirection.up || TraversalDirection.down => Axis.vertical,
    TraversalDirection.left || TraversalDirection.right => Axis.horizontal,
  };

  static TraversalDirection _opposite(TraversalDirection d) => switch (d) {
    TraversalDirection.up => TraversalDirection.down,
    TraversalDirection.down => TraversalDirection.up,
    TraversalDirection.left => TraversalDirection.right,
    TraversalDirection.right => TraversalDirection.left,
  };

  /// [to] lies past [from]'s edge that way (its center does, as in
  /// Flutter's own search).
  static bool _ahead(Rect from, Rect to, TraversalDirection direction) =>
      switch (direction) {
        TraversalDirection.up => to.center.dy <= from.top,
        TraversalDirection.down => to.center.dy >= from.bottom,
        TraversalDirection.left => to.center.dx <= from.left,
        TraversalDirection.right => to.center.dx >= from.right,
      };

  /// How far [to] is the way it moves: from [from]'s edge to [to]'s.
  static double _along(Rect from, Rect to, TraversalDirection direction) =>
      math.max(0, switch (direction) {
        TraversalDirection.up => from.top - to.bottom,
        TraversalDirection.down => to.top - from.bottom,
        TraversalDirection.left => from.left - to.right,
        TraversalDirection.right => to.left - from.right,
      });

  /// Whether they share some of their extent across the way it moves.
  static bool _overlaps(Rect from, Rect to, Axis along) => switch (along) {
    Axis.vertical =>
      math.min(from.right, to.right) > math.max(from.left, to.left),
    Axis.horizontal =>
      math.min(from.bottom, to.bottom) > math.max(from.top, to.top),
  };

  /// The gap between them across the way it moves; 0 when they overlap.
  static double _across(Rect from, Rect to, Axis along) => switch (along) {
    Axis.vertical => math.max(
      0,
      math.max(to.left - from.right, from.left - to.right),
    ),
    Axis.horizontal => math.max(
      0,
      math.max(to.top - from.bottom, from.top - to.bottom),
    ),
  };

  static ScrollableState? _scrollableOf(FocusNode node, Axis axis) {
    final context = node.context;
    return context == null ? null : Scrollable.maybeOf(context, axis: axis);
  }
}

/// The last move: back the opposite way from [to] returns to [from].
class _Move {
  FocusNode? from;
  FocusNode? to;
  TraversalDirection? direction;
}

/// A line of controls the arrows along [axis] stay in (a row of cards, the
/// top bar): at its ends they stop. The other arrows leave it as usual.
class FocusLane extends StatefulWidget {
  const FocusLane({
    super.key,
    this.axis = Axis.horizontal,
    required this.child,
  });

  final Axis axis;
  final Widget child;

  static final _axes = Expando<Axis>('FocusLane');

  /// The nearest lane along [axis] around [node].
  static FocusNode? _of(FocusNode node, Axis axis) {
    for (final ancestor in node.ancestors) {
      if (_axes[ancestor] == axis) return ancestor;
    }
    return null;
  }

  @override
  State<FocusLane> createState() => _FocusLaneState();
}

class _FocusLaneState extends State<FocusLane> {
  final _node = FocusNode(
    debugLabel: 'FocusLane',
    skipTraversal: true,
    canRequestFocus: false,
  );

  @override
  void initState() {
    super.initState();
    FocusLane._axes[_node] = widget.axis;
  }

  @override
  void didUpdateWidget(FocusLane oldWidget) {
    super.didUpdateWidget(oldWidget);
    FocusLane._axes[_node] = widget.axis;
  }

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Focus(focusNode: _node, child: widget.child);
}

/// Around a part of a page shown whole when the focus goes into it (the
/// home's carousel), instead of only the control with the focus. A
/// [FocusLane] is too (a row's title with its cards).
class RevealWhole extends StatelessWidget {
  const RevealWhole({super.key, required this.child});

  final Widget child;

  /// What to show whole down the page for the focus at [context]: the
  /// nearest [RevealWhole], else the nearest [FocusLane].
  static BuildContext? _around(BuildContext context) {
    BuildContext? lane;
    BuildContext? whole;
    context.visitAncestorElements((element) {
      if (element.widget is RevealWhole) {
        whole = element;
        return false;
      }
      if (element.widget is FocusLane) lane ??= element;
      return true;
    });
    return whole ?? lane;
  }

  @override
  Widget build(BuildContext context) => child;
}

/// How much of the top of [child], a scrolling page, something covers (the
/// floating top bar): the focus is scrolled clear of it.
class CoveredTop extends InheritedWidget {
  const CoveredTop({super.key, required this.extent, required super.child});

  final double extent;

  static double of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<CoveredTop>()?.extent ?? 0;

  @override
  bool updateShouldNotify(CoveredTop oldWidget) => extent != oldWidget.extent;
}

/// Focuses [node] and scrolls each list it is in as little as it takes to
/// show it whole: clear of the top bar over the page ([CoveredTop]), of
/// the system's insets and a TV's overscan (`MediaQuery.padding`), and,
/// sideways, of the page's margin. Down the page it shows the whole
/// [RevealWhole] or [FocusLane] the focus is in (a row's title with the
/// card). First, with a remote, a keyboard the center opened goes
/// ([putKeyboardAway]).
///
/// The arguments of Flutter's own callback are not needed: the least
/// scroll is right whichever way the focus came.
void revealFocus(
  FocusNode node, {
  ScrollPositionAlignmentPolicy? alignmentPolicy,
  double? alignment,
  Duration? duration,
  Curve? curve,
}) {
  putKeyboardAway();
  node.requestFocus();
  final context = node.context;
  if (context == null) return;
  final whole = RevealWhole._around(context);
  var scrollable = Scrollable.maybeOf(context);
  while (scrollable != null) {
    final vertical = scrollable.position.axis == Axis.vertical;
    // Down the page the whole row shows; along a row, the card.
    final target = vertical && whole != null && _inside(whole, scrollable)
        ? whole
        : context;
    _keepClear(scrollable, target, vertical);
    scrollable = Scrollable.maybeOf(scrollable.context);
  }
}

bool _inside(BuildContext child, ScrollableState scrollable) {
  var inside = false;
  child.visitAncestorElements((element) {
    if (element == scrollable.context) {
      inside = true;
      return false;
    }
    return true;
  });
  return inside;
}

void _keepClear(
  ScrollableState scrollable,
  BuildContext target,
  bool vertical,
) {
  final box = target.findRenderObject();
  if (box is! RenderBox || !box.attached || !box.hasSize) return;
  // Each list's own viewport: with nested lists, the nearest one may be the
  // other.
  final viewport = _viewportOf(scrollable);
  if (viewport == null) return;
  final position = scrollable.position;
  if (!position.hasContentDimensions) return;
  final padding = MediaQuery.paddingOf(target);
  final double before;
  final double after;
  if (vertical) {
    before = math.max(CoveredTop.of(target), padding.top);
    after = padding.bottom;
  } else {
    final margin = WindowSize.of(target).margin;
    before = margin + padding.left;
    after = margin + padding.right;
  }
  // The scroll offsets that put its start at the viewport's start, and its
  // end at the viewport's end.
  final start = viewport.getOffsetToReveal(box, 0).offset;
  final end = viewport.getOffsetToReveal(box, 1).offset;
  final low = end + after;
  final high = start - before;
  var pixels = position.pixels;
  if (pixels > high) {
    pixels = high;
  } else if (pixels < low) {
    pixels = math.min(low, high);
  }
  pixels = pixels.clamp(position.minScrollExtent, position.maxScrollExtent);
  if (pixels != position.pixels) position.jumpTo(pixels);
}

/// The viewport [scrollable] scrolls (its render object's descendant).
RenderAbstractViewport? _viewportOf(ScrollableState scrollable) {
  RenderAbstractViewport? found;
  void visit(RenderObject object) {
    if (found != null) return;
    if (object is RenderAbstractViewport) {
      found = object;
      return;
    }
    object.visitChildren(visit);
  }

  scrollable.context.findRenderObject()?.visitChildren(visit);
  return found;
}

/// Puts [AppTraversalPolicy] over [child] (the app's routes), one for the
/// app's life: it remembers the last move. A remote's center held down
/// presses a control once, not again with every repeat Android sends
/// (Flutter's own shortcut takes repeats): held, it is a long press,
/// which some controls read themselves (a card's actions, the player's
/// padlock).
class AppFocusTraversal extends StatefulWidget {
  const AppFocusTraversal({super.key, required this.child});

  final Widget child;

  @override
  State<AppFocusTraversal> createState() => _AppFocusTraversalState();
}

class _AppFocusTraversalState extends State<AppFocusTraversal> {
  final _policy = AppTraversalPolicy();

  @override
  Widget build(BuildContext context) => Shortcuts(
    shortcuts: const {_HeldCenter(): DoNothingAndStopPropagationIntent()},
    child: FocusTraversalGroup(policy: _policy, child: widget.child),
  );
}

/// The remote's center, repeating while held.
class _HeldCenter extends ShortcutActivator {
  const _HeldCenter();

  @override
  Iterable<LogicalKeyboardKey> get triggers => const [
    LogicalKeyboardKey.select,
  ];

  @override
  bool accepts(KeyEvent event, HardwareKeyboard state) =>
      event is KeyRepeatEvent && event.logicalKey == LogicalKeyboardKey.select;

  @override
  String debugDescribeKeys() => 'Select (held)';
}

/// Once built, gives the first control in [child] the focus when
/// [enabled], even when something else on the screen has it (unlike
/// `autofocus`): for a control that replaces the focused one, such as the
/// next slide's button.
class TakeFocus extends StatefulWidget {
  const TakeFocus({super.key, required this.enabled, required this.child});

  final bool enabled;
  final Widget child;

  @override
  State<TakeFocus> createState() => _TakeFocusState();
}

class _TakeFocusState extends State<TakeFocus> {
  final _node = FocusNode(
    debugLabel: 'TakeFocus',
    skipTraversal: true,
    canRequestFocus: false,
  );

  @override
  void initState() {
    super.initState();
    if (!widget.enabled) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _node.traversalDescendants.firstOrNull?.requestFocus();
    });
  }

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Focus(focusNode: _node, child: widget.child);
}

/// Around a one-line text field: ↑ and ↓ leave it for what is above or
/// below (the field would keep them, for a caret that has nowhere to go);
/// ← and → stay with the caret. On a TV this is the way out of a search
/// field to its results.
class ArrowsLeaveField extends StatelessWidget {
  const ArrowsLeaveField({super.key, required this.child});

  final Widget child;

  static void _move(TraversalDirection direction) =>
      FocusManager.instance.primaryFocus?.focusInDirection(direction);

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
          _move(TraversalDirection.down),
      const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
          _move(TraversalDirection.up),
    },
    child: child,
  );
}
