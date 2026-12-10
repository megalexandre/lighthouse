import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../l10n/l10n.dart';

class HeroArrow extends StatelessWidget {
  const HeroArrow({
    super.key,
    required this.buttonKey,
    required this.forward,
    required this.onTap,
  });

  /// On the button itself (the arrow's area is the carousel's height).
  final Key buttonKey;
  final bool forward;
  final VoidCallback onTap;

  @override
  // For the mouse only: with the keys, ← and → on the slide's buttons turn
  // it, and the focus would stop on the arrows on its way up to the bar.
  Widget build(BuildContext context) => ExcludeFocus(
    child: Align(
      alignment: forward ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        // Clear of a notch, or of the edges a TV may hide (its overscan).
        padding: EdgeInsets.only(
          left: 8 + MediaQuery.paddingOf(context).left,
          right: 8 + MediaQuery.paddingOf(context).right,
        ),
        child: IconButton(
          key: buttonKey,
          tooltip: forward ? context.l10n.next : context.l10n.previous,
          onPressed: onTap,
          iconSize: 44,
          color: context.tokens.osdInk,
          icon: Icon(forward ? Icons.chevron_right : Icons.chevron_left),
          // On a shaded pill: the bare arrow was lost over a light picture.
          style: ButtonStyle(
            fixedSize: const WidgetStatePropertyAll(Size(56, 96)),
            shape: const WidgetStatePropertyAll(StadiumBorder()),
            backgroundColor: WidgetStateProperty.resolveWith(
              (s) => context.tokens.mediaShade.withValues(
                alpha: s.contains(WidgetState.hovered) ? 0.6 : 0.35,
              ),
            ),
            overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          ),
        ),
      ),
    ),
  );
}

/// One slide's dot: a button to it, or only a mark of where the carousel
/// is when [onTap] is null (on touch, where the carousel is swiped).
class HeroDot extends StatelessWidget {
  const HeroDot({super.key, required this.on, this.onTap});

  final bool on;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final dot = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: on ? 18 : 6,
        height: 6,
        decoration: BoxDecoration(
          color: on
              ? context.tokens.osdInk
              : context.tokens.osdInk.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(3),
        ),
      ),
    );
    final onTap = this.onTap;
    if (onTap == null) return ExcludeSemantics(child: dot);
    return Semantics(
      button: true,
      selected: on,
      label: context.l10n.slide,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: dot,
      ),
    );
  }
}
