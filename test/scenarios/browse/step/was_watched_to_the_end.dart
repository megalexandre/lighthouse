import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/models/user_item_data_dto.dart';

import 'world.dart';

/// Usage: Given {'Test Show'} was watched to the end
///
/// Every episode of the series: the server has no next one up.
Future<void> wasWatchedToTheEnd(WidgetTester tester, String series) async {
  final id = itemNamed(series).id;
  app.library
    ..nextUpItems = []
    ..episodeItems = [
      for (final e in app.library.episodeItems)
        e.seriesId == id
            ? e.copyWith(userData: const UserItemDataDto(played: true))
            : e,
    ];
}
