import 'package:material_ui/material_ui.dart';

import '../core/theme/app_tokens.dart';
import 'focus_ring.dart';

/// - [AppButtonKind.primary]: the theme's main button; one per screen
///   (Play, Resume).
/// - [AppButtonKind.secondary]: a see-through surface (Start over).
/// - [AppButtonKind.ghost]: no surface until hovered.
enum AppButtonKind { primary, secondary, ghost }

/// How high a button is, and its text and icon with it.
enum AppButtonSize {
  /// Everywhere: as high as a field.
  medium(AppTokens.buttonMedium, icon: 22),

  /// Over the home carousel's picture.
  large(AppTokens.buttonLarge, icon: 28);

  const AppButtonSize(this.height, {required this.icon});

  final double height;
  final double icon;
}

/// The see-through surface of round and secondary buttons: [ink] over
/// whatever is behind, so it shows on a picture as on a plain page.
Color _glass(Color ink, Set<WidgetState> states) => ink.withValues(
  alpha: states.contains(WidgetState.disabled)
      ? 0.08
      : states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.pressed)
      ? 0.3
      : 0.18,
);

/// The design system's labelled button: medium radius, a bold label, an
/// optional icon on its left. The same everywhere, so that the main button
/// is known at a glance; the theme picks its colours
/// (`components.primaryButton`).
///
/// Disabled: 38 % opacity. Focus: the [FocusRing].
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.kind = AppButtonKind.primary,
    this.size = AppButtonSize.medium,
    this.onPicture = false,
    this.autofocus = false,
  });

  const AppButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.autofocus = false,
  }) : kind = AppButtonKind.secondary,
       size = AppButtonSize.medium,
       onPicture = false;

  const AppButton.ghost({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.autofocus = false,
  }) : kind = AppButtonKind.ghost,
       size = AppButtonSize.medium,
       onPicture = false;

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final AppButtonKind kind;
  final AppButtonSize size;

  /// A main button straight on a picture (the home carousel), which is dark
  /// whatever the mode: always the bright one, its ring too.
  final bool onPicture;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final tokens = context.tokens;
    final foreground = switch (kind) {
      AppButtonKind.primary =>
        onPicture ? tokens.mediaButtonInk : tokens.onPrimaryButton,
      _ => ink,
    };
    Color fade(Color c) => c.withValues(alpha: c.a * 0.38);
    Color background(Set<WidgetState> states) {
      final over =
          states.contains(WidgetState.hovered) ||
          states.contains(WidgetState.pressed);
      switch (kind) {
        case AppButtonKind.primary:
          final (plain, hovered) = onPicture
              ? (tokens.osdInk, tokens.mediaButtonHover)
              : (tokens.primaryButton, tokens.primaryButtonHover);
          return states.contains(WidgetState.disabled)
              ? fade(plain)
              : over
              ? hovered
              : plain;
        case AppButtonKind.secondary:
          return _glass(ink, states);
        case AppButtonKind.ghost:
          return over ? _glass(ink, const {}) : Colors.transparent;
      }
    }

    final color = WidgetStateProperty.resolveWith(
      (states) =>
          states.contains(WidgetState.disabled) ? fade(foreground) : foreground,
    );
    final radius = BorderRadius.circular(tokens.radiusMd);
    final text = switch (size) {
      AppButtonSize.medium => theme.textTheme.titleMedium,
      AppButtonSize.large => theme.textTheme.titleLarge,
    };
    final style = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size.square(size.height)),
      fixedSize: WidgetStatePropertyAll(Size.fromHeight(size.height)),
      visualDensity: VisualDensity.standard,
      // An icon has air of its own: less room on its side looks even.
      padding: WidgetStatePropertyAll(
        EdgeInsets.only(
          left: tokens.space(icon == null ? 5 : 4),
          right: tokens.space(size == AppButtonSize.large ? 6 : 5),
        ),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: radius),
      ),
      textStyle: WidgetStatePropertyAll(
        text?.copyWith(fontWeight: FontWeight.w700),
      ),
      iconSize: WidgetStatePropertyAll(size.icon),
      elevation: const WidgetStatePropertyAll(0),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      backgroundColor: WidgetStateProperty.resolveWith(background),
      foregroundColor: color,
      iconColor: color,
    );
    final child = Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);
    return FocusRing(
      borderRadius: radius,
      color: onPicture ? tokens.osdInk : null,
      child: icon == null
          ? TextButton(
              style: style,
              autofocus: autofocus,
              onPressed: onPressed,
              child: child,
            )
          : TextButton.icon(
              style: style,
              autofocus: autofocus,
              onPressed: onPressed,
              icon: Icon(icon),
              label: child,
            ),
    );
  }
}

/// A round icon button on a see-through surface, as high as the
/// [AppButton] beside it (Mark as watched, More info). [selected] shows the
/// icon in the accent.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.selected = false,
    this.size = AppButtonSize.medium,
    this.onPicture = false,
    this.autofocus = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool selected;
  final AppButtonSize size;

  /// See [AppButton.onPicture].
  final bool onPicture;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final ink = onPicture ? tokens.osdInk : scheme.onSurface;
    final pill = BorderRadius.circular(tokens.radiusPill);
    return FocusRing(
      borderRadius: pill,
      color: onPicture ? ink : null,
      child: IconButton(
        autofocus: autofocus,
        tooltip: tooltip,
        isSelected: selected,
        onPressed: onPressed,
        icon: Icon(icon),
        style: ButtonStyle(
          fixedSize: WidgetStatePropertyAll(Size.square(size.height)),
          minimumSize: WidgetStatePropertyAll(Size.square(size.height)),
          visualDensity: VisualDensity.standard,
          iconSize: WidgetStatePropertyAll(size.icon),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: pill),
          ),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => _glass(ink, states),
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? ink.withValues(alpha: 0.38)
                : states.contains(WidgetState.selected)
                ? scheme.primary
                : ink,
          ),
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        ),
      ),
    );
  }
}
