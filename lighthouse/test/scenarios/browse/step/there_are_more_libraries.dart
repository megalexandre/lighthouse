import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/models/base_item_dto.dart';

import 'world.dart';

/// Usage: Given there are {12} more libraries
///
/// Movie libraries named 'Library 1' and on, after the others: more than
/// a bar has room for.
Future<void> thereAreMoreLibraries(WidgetTester tester, num count) async {
  app.library.viewItems = [
    ...app.library.viewItems,
    for (var n = 1; n <= count; n++)
      BaseItemDto(
        id: 'view-library-$n',
        name: 'Library $n',
        type: BaseItemKind.collectionFolder,
        collectionType: 'movies',
      ),
  ];
}
