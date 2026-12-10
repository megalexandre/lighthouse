import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/home/presentation/floating_top_bar.dart';

import 'world.dart';

/// Usage: Then I see {'Library 12'} under More
///
/// In its menu, once open.
Future<void> iSeeUnderMore(WidgetTester tester, String library) async {
  expect(
    find.byKey(FloatingTopBar.moreItem(itemNamed(library).id)),
    findsOneWidget,
  );
}
