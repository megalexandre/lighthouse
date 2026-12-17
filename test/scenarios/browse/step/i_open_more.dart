import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/home/presentation/floating_top_bar.dart';

/// Usage: When I open More
///
/// The top bar's menu of the libraries without a tab.
Future<void> iOpenMore(WidgetTester tester) async {
  await tester.tap(find.byKey(FloatingTopBar.moreTab));
  await tester.pumpAndSettle();
}
