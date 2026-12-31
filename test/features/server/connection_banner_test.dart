import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/core/theme/design_tokens.dart';
import 'package:lighthouse/core/theme/theme_builder.dart';
import 'package:lighthouse/features/server/application/connection_controller.dart';
import 'package:lighthouse/features/server/presentation/connection_banner.dart';
import 'package:lighthouse/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';

void main() {
  testWidgets('the status bar is kept clear of once, not twice', (
    tester,
  ) async {
    final app = TestApp()
      ..signIn()
      ..serverUp = false;
    final container = app.container();
    late double top;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: buildTheme(
            DesignTokens.parse(
              File('assets/themes/lanterna.json').readAsStringSync(),
            ),
            Brightness.dark,
          ),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (context, _) => MediaQuery(
            data: const MediaQueryData(
              padding: EdgeInsets.only(top: 40),
              viewPadding: EdgeInsets.only(top: 40),
            ),
            child: ConnectionBanner(
              child: Builder(
                builder: (context) {
                  top = MediaQuery.paddingOf(context).top;
                  return const SizedBox.expand();
                },
              ),
            ),
          ),
          home: const SizedBox.shrink(),
        ),
      ),
    );
    expect(find.byKey(ConnectionBanner.banner), findsNothing);
    expect(top, 40);

    container.read(connectionProvider.notifier).startedAway();
    await tester.pump();
    expect(find.byKey(ConnectionBanner.banner), findsOneWidget);
    expect(top, 0);

    // Stops the retries, and lets what the providers began end.
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
    await tester.pump(const Duration(seconds: 1));
  });
}
