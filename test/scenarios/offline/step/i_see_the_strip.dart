import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/server/presentation/connection_banner.dart';

/// Usage: Then I see the strip {'No connection'}
Future<void> iSeeTheStrip(WidgetTester tester, String text) async {
  expect(
    find.descendant(
      of: find.byKey(ConnectionBanner.banner),
      matching: find.text(text),
    ),
    findsOneWidget,
  );
  expect(find.byKey(ConnectionBanner.retryButton), findsOneWidget);
}
