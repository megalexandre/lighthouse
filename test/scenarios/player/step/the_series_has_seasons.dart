import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/models/base_item_dto.dart';

import 'world.dart';

/// Usage: Given the series has {12} seasons
///
/// After the first, seasons 2 to [count] of one episode each:
/// `episode-s2`... named "Episode of season 2"...
Future<void> theSeriesHasSeasons(WidgetTester tester, num count) async {
  app.library.episodeItems = [
    ...app.library.episodeItems,
    for (var n = 2; n <= count; n++)
      BaseItemDto(
        id: 'episode-s$n',
        name: 'Episode of season $n',
        type: BaseItemKind.episode,
        indexNumber: 1,
        parentIndexNumber: n,
        seriesId: 'series-1',
        seriesName: 'Test Show',
        seasonId: 'season-$n',
        seasonName: 'Season $n',
      ),
  ];
}
