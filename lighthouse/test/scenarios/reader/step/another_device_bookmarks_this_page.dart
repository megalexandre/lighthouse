import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/application/reader_controller.dart';
import 'package:lighthouse/features/reader/data/bookmark.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';

import 'world.dart';

/// Usage: And another device bookmarks this page
///
/// The page shown, saved on the server by another device: this one finds
/// it at its next sync (when the book opens again).
Future<void> anotherDeviceBookmarksThisPage(WidgetTester tester) async {
  final itemId = tester.widget<ReaderScreen>(find.byType(ReaderScreen)).itemId;
  final session = app
      .containerOf(tester)
      .read(readerControllerProvider(itemId))
      .value!;
  app.books.remoteBookmarksOf[itemId] = [
    Bookmark(
      id: 'from-another-device',
      at: session.document.fractionOf(session.page),
      updated: DateTime.utc(2026),
    ),
  ];
}
