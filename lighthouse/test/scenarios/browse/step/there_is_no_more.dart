import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/home/presentation/floating_top_bar.dart';

/// Usage: And there is no More
///
/// Every library has its tab.
Future<void> thereIsNoMore(WidgetTester tester) async {
  expect(find.byKey(FloatingTopBar.moreTab), findsNothing);
}
