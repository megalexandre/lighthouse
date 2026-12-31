import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/home/presentation/home_screen.dart';
import 'package:lighthouse/features/library/presentation/item_card.dart';

import 'world.dart';

/// Usage: And home shows {'HEVC Movie'}
Future<void> homeShows(WidgetTester tester, String name) async {
  expect(find.byType(HomeScreen), findsOneWidget);
  expect(find.byKey(ItemCard.keyFor(itemNamed(name).id)), findsOneWidget);
}
