import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';
import 'package:lighthouse/features/reader/presentation/search_palette.dart';

/// Usage: When I type {'chapter'} in the search
///
/// In the search's field (open, with the focus), then the pause that
/// starts the search.
Future<void> iTypeInTheSearch(WidgetTester tester, String words) async {
  await tester.enterText(find.byKey(ReaderScreen.searchField), words);
  await tester.pump(SearchPalette.pause);
  await tester.pumpAndSettle();
}
