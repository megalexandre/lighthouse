import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/home/presentation/floating_top_bar.dart';

import 'world.dart';

/// Usage: Then there is no {'Playlists'} tab
///
/// In the bar over the screen.
Future<void> thereIsNoTab(WidgetTester tester, String library) async {
  expect(find.byKey(FloatingTopBar.tab(itemNamed(library).id)), findsNothing);
}
