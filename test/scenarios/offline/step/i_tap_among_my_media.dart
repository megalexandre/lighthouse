import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/home/presentation/home_screen.dart';
import 'package:lighthouse/features/library/presentation/library_screen.dart';

/// Usage: When I tap {'Movies'} among my media
Future<void> iTapAmongMyMedia(WidgetTester tester, String name) async {
  await tester.tap(
    find.descendant(
      of: find.byKey(HomeScreen.viewsRow),
      matching: find.text(name),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.byType(LibraryScreen), findsOneWidget);
}
