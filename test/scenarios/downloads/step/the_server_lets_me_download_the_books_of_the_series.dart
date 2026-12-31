import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes.dart';
import 'world.dart';

/// Usage: Given the server lets me download the books of the series
///
/// Without their size, which 12.4 does not tell.
Future<void> theServerLetsMeDownloadTheBooksOfTheSeries(
  WidgetTester tester,
) async {
  final volumes = app.library.seriesVolumes;
  for (final book in volumes) {
    letDownloadPart(book, 0);
    app.downloadSource.sizes.remove(book.id);
  }
  app.downloadSource.folders[TestItems.testSeries.id] = (
    name: TestItems.testSeries.name,
    books: [for (final book in volumes) book.id],
  );
}
