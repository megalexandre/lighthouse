import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Given the series' volumes are EPUBs
///
/// Each one the fixture novel (four pages), laid out by the reader.
Future<void> theSeriesVolumesAreEpubs(WidgetTester tester) async {
  for (var n = 1; n <= 3; n++) {
    app.books.extraFiles['series-vol-$n'] =
        'fixtures/media/books/Test Author/Test Novel/Test Novel.epub';
  }
}
