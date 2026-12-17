import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/core/config.dart';
import 'package:material_ui/material_ui.dart';

/// Usage: Then the licenses page is for {'Lighthouse'}
///
/// Flutter's license page, headed with the app's name, version and
/// license. What it lists is test/core/licenses_test.dart's.
Future<void> theLicensesPageIsFor(WidgetTester tester, String name) async {
  final page = find.byType(LicensePage);
  expect(page, findsOneWidget);
  expect(find.descendant(of: page, matching: find.text(name)), findsWidgets);
  expect(
    find.descendant(of: page, matching: find.text(appVersion)),
    findsOneWidget,
  );
  expect(
    find.descendant(
      of: page,
      matching: find.text(
        'Free software under the GNU GPL, version 3 or later.',
      ),
    ),
    findsOneWidget,
  );
}
