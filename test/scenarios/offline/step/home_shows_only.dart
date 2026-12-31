import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/home/presentation/home_screen.dart';
import 'package:lighthouse/features/library/presentation/item_card.dart';

/// Usage: And home shows only {'Test Movie, Test Comic'}
///
/// In its rows; the libraries themselves aside.
Future<void> homeShowsOnly(WidgetTester tester, String names) async {
  expect(find.byType(HomeScreen), findsOneWidget);
  expect({
    for (final card in tester.widgetList<ItemCard>(find.byType(ItemCard)))
      if (!card.item.type.isFolder) card.item.name,
  }, names.split(', ').toSet());
}
