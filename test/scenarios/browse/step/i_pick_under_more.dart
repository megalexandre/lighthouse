import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/home/presentation/floating_top_bar.dart';

import 'world.dart';

/// Usage: When I pick {'Library 12'} under More
///
/// In its menu, once open.
Future<void> iPickUnderMore(WidgetTester tester, String library) async {
  await tester.tap(find.byKey(FloatingTopBar.moreItem(itemNamed(library).id)));
  await tester.pumpAndSettle();
}
