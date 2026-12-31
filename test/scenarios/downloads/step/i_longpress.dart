import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/library/presentation/item_card.dart';

import 'world.dart';

/// Usage: When I long-press {'Test Movie'}
///
/// Its card, with a finger.
Future<void> iLongpress(WidgetTester tester, String name) async {
  await tester.longPress(find.byKey(ItemCard.keyFor(movieNamed(name).id)));
  await tester.pumpAndSettle();
}
