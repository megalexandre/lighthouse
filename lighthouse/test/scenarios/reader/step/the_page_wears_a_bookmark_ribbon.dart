import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';

/// Usage: Then the page wears a bookmark ribbon
Future<void> thePageWearsABookmarkRibbon(WidgetTester tester) async {
  expect(find.byKey(ReaderScreen.ribbon), findsOneWidget);
}
