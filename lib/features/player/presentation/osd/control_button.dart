import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/l10n.dart';
import '../../../../widgets/focus_ring.dart';
import '../../../../widgets/player_glyph.dart';

/// A round icon button over the video (the design system's ControlButton):
/// 44 px, the icon in `osd-ink`; hover `osd-hover`; focus the ring in
/// `osd-accent`; [active] (subtitles on) the icon in `osd-accent`;
/// disabled 38 %. The tooltip names the key: "Subtitles (S)".
class ControlButton extends StatelessWidget {
  const ControlButton({
    super.key,
    required PlayerGlyph this.icon,
    required this.label,
    required this.onPressed,
    this.shortcut,
    this.active = false,
    this.size = 44,
    this.iconSize = 24,
    this.focusNode,
  }) : material = null;

  /// With one of Material's icons, for what the player's own glyphs do not
  /// draw (the arrows of a list).
  const ControlButton.material({
    super.key,
    required IconData this.material,
    required this.label,
    required this.onPressed,
    this.shortcut,
    this.active = false,
    this.size = 44,
    this.iconSize = 24,
    this.focusNode,
  }) : icon = null;

  final PlayerGlyph? icon;
  final IconData? material;

  /// What it does ("Subtitles"), for the tooltip and screen readers.
  final String label;

  /// The key that does the same ("S"), shown in the tooltip.
  final String? shortcut;
  final VoidCallback? onPressed;
  final bool active;
  final double size;
  final double iconSize;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final pill = BorderRadius.circular(tokens.radiusPill);
    final ink = active ? tokens.osdAccent : tokens.osdInk;
    return FocusRing(
      borderRadius: pill,
      color: tokens.osdAccent,
      child: IconButton(
        focusNode: focusNode,
        tooltip: shortcut == null
            ? label
            : context.l10n.withShortcut(label, shortcut!),
        onPressed: onPressed,
        iconSize: iconSize,
        icon: icon == null ? Icon(material) : GlyphIcon(icon!),
        style: ButtonStyle(
          fixedSize: WidgetStatePropertyAll(Size.square(size)),
          minimumSize: WidgetStatePropertyAll(Size.square(size)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: pill),
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? ink.withValues(alpha: 0.38)
                : ink,
          ),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                !states.contains(WidgetState.disabled) &&
                    (states.contains(WidgetState.hovered) ||
                        states.contains(WidgetState.pressed))
                ? tokens.osdHover
                : Colors.transparent,
          ),
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        ),
      ),
    );
  }
}

/// Beside the big play button, on a paused video: −10 s and +10 s, a
/// 56 px disc in `osd-surface` (`osd-hover` under the mouse) so they read
/// over any picture, the icon in `osd-ink`.
class CenterSeekButton extends StatelessWidget {
  const CenterSeekButton({
    super.key,
    required this.icon,
    required this.label,
    required this.shortcut,
    required this.onPressed,
  });

  final PlayerGlyph icon;
  final String label;
  final String shortcut;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final pill = BorderRadius.circular(tokens.radiusPill);
    return FocusRing(
      borderRadius: pill,
      color: tokens.osdAccent,
      child: IconButton(
        tooltip: context.l10n.withShortcut(label, shortcut),
        onPressed: onPressed,
        iconSize: 32,
        icon: GlyphIcon(icon),
        style: ButtonStyle(
          fixedSize: const WidgetStatePropertyAll(Size.square(56)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: pill),
          ),
          foregroundColor: WidgetStatePropertyAll(tokens.osdInk),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.hovered) ||
                    states.contains(WidgetState.pressed)
                ? tokens.osdHover
                : tokens.osdSurface,
          ),
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        ),
      ),
    );
  }
}

/// The big play button in the middle of a paused video: an 80 px disc of
/// `osd-surface`, see-through so the picture shows, that turns
/// `osd-accent` under the mouse.
class CenterPlayButton extends StatelessWidget {
  const CenterPlayButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final pill = BorderRadius.circular(tokens.radiusPill);
    return FocusRing(
      borderRadius: pill,
      color: tokens.osdInk,
      child: IconButton(
        tooltip: context.l10n.withShortcut(
          context.l10n.play,
          context.l10n.keySpace,
        ),
        onPressed: onPressed,
        iconSize: 40,
        icon: const GlyphIcon(PlayerGlyph.play),
        style: ButtonStyle(
          fixedSize: const WidgetStatePropertyAll(Size.square(80)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: pill),
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => _lit(states) ? tokens.osdAccentInk : tokens.osdInk,
          ),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => _lit(states)
                ? tokens.osdAccent
                : tokens.osdSurface.withValues(alpha: 0.6),
          ),
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        ),
      ),
    );
  }
}

bool _lit(Set<WidgetState> states) =>
    states.contains(WidgetState.hovered) ||
    states.contains(WidgetState.focused) ||
    states.contains(WidgetState.pressed);
