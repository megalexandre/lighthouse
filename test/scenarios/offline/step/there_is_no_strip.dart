import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/server/presentation/connection_banner.dart';

/// Usage: Then there is no strip
Future<void> thereIsNoStrip(WidgetTester tester) async {
  expect(find.byKey(ConnectionBanner.banner), findsNothing);
}
