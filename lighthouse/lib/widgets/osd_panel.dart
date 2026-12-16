import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_tokens.dart';
import '../core/theme/appearance.dart';

/// A dark glass panel floating over a picture or a page: the player's side
/// panel (episodes, chapters) and the reader's contents and display
/// settings share it, so they look the same. What is behind it is blurred,
/// so its text reads over any frame or page (its surface is see-through),
/// and the controls in it take the `osd-*` colours ([OsdTheme]).
class OsdPanel extends StatelessWidget {
  const OsdPanel({super.key, required this.child});

  /// How wide a panel beside the picture is: about four tenths of the
  /// window, between these, and never wider than the window allows.
  static const minWidth = 300.0;
  static const maxWidth = 400.0;

  static double widthIn(BuildContext context) {
    final window = MediaQuery.sizeOf(context).width;
    return math.min(
      window - 2 * context.tokens.space(4),
      (window * 0.42).clamp(minWidth, maxWidth),
    );
  }

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return ClipRRect(
      borderRadius: BorderRadius.circular(tokens.radiusLg),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Material(
          color: tokens.osdSurface,
          child: OsdTheme(child: child),
        ),
      ),
    );
  }
}

/// The app's dark theme, with Material's controls (tabs, lists, segmented
/// buttons, fields) in the `osd-*` colours: on a dark glass panel whatever
/// the app's mode, as the player's and the reader's controls always are.
class OsdTheme extends ConsumerWidget {
  const OsdTheme({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = ref.watch(appThemeProvider).dark;
    final t = dark.extension<AppTokens>()!;
    final radiusMd = BorderRadius.circular(t.radiusMd);
    final tint = t.osdAccent.withValues(alpha: 0.14);
    return Theme(
      data: dark.copyWith(
        colorScheme: dark.colorScheme.copyWith(
          primary: t.osdAccent,
          onPrimary: t.osdAccentInk,
          onSurface: t.osdInk,
          onSurfaceVariant: t.osdInkMuted,
          outline: t.osdTrack,
          outlineVariant: t.osdTrack,
          secondaryContainer: tint,
          onSecondaryContainer: t.osdInk,
        ),
        textTheme: dark.textTheme.apply(
          bodyColor: t.osdInk,
          displayColor: t.osdInk,
        ),
        iconTheme: IconThemeData(color: t.osdInk),
        dividerColor: t.osdTrack,
        hoverColor: t.osdHover,
        tabBarTheme: TabBarThemeData(
          labelColor: t.osdAccent,
          unselectedLabelColor: t.osdInkMuted,
          indicatorColor: t.osdAccent,
          dividerColor: t.osdTrack,
          labelStyle: dark.textTheme.titleSmall,
          unselectedLabelStyle: dark.textTheme.titleSmall,
        ),
        listTileTheme: ListTileThemeData(
          textColor: t.osdInk,
          iconColor: t.osdInkMuted,
          selectedColor: t.osdInk,
          selectedTileColor: tint,
          shape: RoundedRectangleBorder(borderRadius: radiusMd),
          leadingAndTrailingTextStyle: dark.textTheme.labelSmall?.copyWith(
            color: t.osdInkMuted,
          ),
        ),
        segmentedButtonTheme: SegmentedButtonThemeData(
          style: SegmentedButton.styleFrom(
            foregroundColor: t.osdInk,
            selectedForegroundColor: t.osdInk,
            selectedBackgroundColor: t.osdAccent.withValues(alpha: 0.24),
            side: BorderSide(color: t.osdTrack),
          ),
        ),
        inputDecorationTheme: InputDecorationThemeData(
          filled: true,
          fillColor: t.osdHover,
          border: OutlineInputBorder(borderRadius: radiusMd),
          enabledBorder: OutlineInputBorder(
            borderRadius: radiusMd,
            borderSide: BorderSide(color: t.osdTrack),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: radiusMd,
            borderSide: BorderSide(color: t.osdAccent, width: 2),
          ),
        ),
      ),
      child: child,
    );
  }
}
