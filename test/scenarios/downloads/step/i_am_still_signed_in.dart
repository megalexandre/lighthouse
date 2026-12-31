import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/home/presentation/home_screen.dart';

import 'world.dart';

/// Usage: Then I am still signed in
Future<void> iAmStillSignedIn(WidgetTester tester) async {
  expect(app.auth.loggedOut, isEmpty);
  expect(find.byType(HomeScreen), findsOneWidget);
}
