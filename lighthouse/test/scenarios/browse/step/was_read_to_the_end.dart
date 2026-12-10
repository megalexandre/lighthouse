import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/models/user_item_data_dto.dart';

import 'world.dart';

/// Usage: Given {'Test Comic'} was read to the end
///
/// The reader marks a book read on its last page and keeps that place; the
/// server keeps a book's place even when it is read, so it still lists it
/// to continue reading.
Future<void> wasReadToTheEnd(WidgetTester tester, String name) async {
  app.library.books = [
    for (final b in app.library.books)
      b.name == name
          ? b.copyWith(
              userData: const UserItemDataDto(
                played: true,
                playedPercentage: 100,
                playbackPositionTicks: 40000,
              ),
            )
          : b,
  ];
  app.library.resumeBookItems = [
    app.library.books.firstWhere((b) => b.name == name),
  ];
}
