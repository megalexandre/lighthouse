import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/core/theme/app_tokens.dart';
import 'package:lighthouse/core/theme/design_tokens.dart';
import 'package:lighthouse/core/theme/theme_builder.dart';
import 'package:lighthouse/widgets/app_button.dart';
import 'package:material_ui/material_ui.dart';

DesignTokens read(String theme) => DesignTokens.parse(
  File('assets/themes/$theme.json').readAsStringSync(),
  fallback: theme == 'lanterna' ? null : read('lanterna'),
);

/// What is painted behind [button]'s label.
Color fillOf(WidgetTester tester, Finder button) => tester
    .widget<Material>(
      find.descendant(of: button, matching: find.byType(Material)).first,
    )
    .color!;

Color labelOf(WidgetTester tester, String label) =>
    tester.renderObject<RenderParagraph>(find.text(label)).text.style!.color!;

void main() {
  Future<void> pump(WidgetTester tester, String theme, Brightness mode) =>
      tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(read(theme), mode),
          home: Scaffold(
            body: Column(
              children: [
                AppButton(
                  label: 'Play',
                  icon: Icons.play_arrow,
                  onPressed: () {},
                ),
                AppIconButton(
                  icon: Icons.check,
                  tooltip: 'Watched',
                  onPressed: () {},
                ),
                FilledButton(onPressed: () {}, child: const Text('Sign in')),
                TextButton(onPressed: () {}, child: const Text('Cancel')),
              ],
            ),
          ),
        ),
      );

  for (final (theme, mode, fill, label) in [
    ('prime', Brightness.dark, 'ink', 'bg-100'),
    ('prime', Brightness.light, 'ink', 'bg-100'),
    ('lanterna', Brightness.dark, 'accent', 'accent-ink'),
    ('lanterna', Brightness.light, 'accent', 'accent-ink'),
  ]) {
    testWidgets('$theme, ${mode.name}: every main button is $label on $fill', (
      tester,
    ) async {
      await pump(tester, theme, mode);
      final tokens = read(theme);
      Color c(String name) => tokens.color(name, tokens.modeFor(mode));
      expect(fillOf(tester, find.byType(AppButton)), c(fill));
      expect(fillOf(tester, find.byType(FilledButton)), c(fill));
      expect(labelOf(tester, 'Play'), c(label));
      expect(labelOf(tester, 'Sign in'), c(label));
      expect(labelOf(tester, 'Cancel'), c(fill));
    });
  }

  // A desktop's own density takes 8 px off a button that lets it.
  testWidgets(
    'all as high as a field, on any platform',
    (tester) async {
      await pump(tester, 'prime', Brightness.dark);
      for (final type in [AppButton, AppIconButton, FilledButton, TextButton]) {
        expect(
          tester.getSize(find.byType(type).last).height,
          AppTokens.buttonMedium,
          reason: '$type',
        );
      }
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.linux,
      TargetPlatform.android,
    }),
  );
}
