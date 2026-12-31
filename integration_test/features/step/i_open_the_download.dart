import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/library/presentation/item_card.dart';

import '../../support/app.dart';
import 'world.dart' as world;

/// Usage: When I open the download {'Test Movie (2020)'}
///
/// Its card on home, or in the folder just opened; or a track of the album
/// just opened, which a tap plays.
Future<void> iOpenTheDownload(WidgetTester tester, String name) async {
  final text = find.text(name).hitTestable();
  await waitFor(tester, text);
  final card = find.descendant(of: find.byType(ItemCard), matching: text);
  await tapOn(tester, (card.evaluate().isEmpty ? text : card).first);
  world.item = name;
}
