import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/models/base_item_dto.dart';

import 'world.dart';

/// Usage: Given {'Test Show'} has a second season with {'Episode 4'}
///
/// Season 2, with that one episode in it.
Future<void> hasASecondSeasonWith(
  WidgetTester tester,
  String series,
  String episode,
) async {
  final show = itemNamed(series);
  final season = BaseItemDto(
    id: 'season-2',
    name: 'Season 2',
    type: BaseItemKind.season,
    indexNumber: 2,
    seriesId: show.id,
    seriesName: show.name,
  );
  app.library
    ..seasonItems = [...app.library.seasonItems, season]
    ..episodeItems = [
      ...app.library.episodeItems,
      BaseItemDto(
        id: 'episode-s2',
        name: episode,
        type: BaseItemKind.episode,
        indexNumber: 1,
        parentIndexNumber: 2,
        seriesId: show.id,
        seriesName: show.name,
        seasonId: season.id,
      ),
    ];
}
