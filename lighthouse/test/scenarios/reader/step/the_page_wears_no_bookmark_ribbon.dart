import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';

/// Usage: Then the page wears no bookmark ribbon
Future<void> thePageWearsNoBookmarkRibbon(WidgetTester tester) async {
  expect(find.byKey(ReaderScreen.ribbon), findsNothing);
}
