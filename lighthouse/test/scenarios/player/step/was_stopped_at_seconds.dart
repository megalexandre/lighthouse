import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/models/base_item_dto.dart';
import 'package:lighthouse/api/models/user_item_data_dto.dart';

import 'world.dart';

/// Usage: Given {'movie-1'} was stopped at {64} seconds
///
/// The server keeps that place for it (a movie or an episode).
Future<void> wasStoppedAtSeconds(
  WidgetTester tester,
  String itemId,
  num seconds,
) async {
  BaseItemDto stopped(BaseItemDto item) => item.id == itemId
      ? item.copyWith(
          userData: UserItemDataDto(
            playbackPositionTicks: (seconds * ticksPerSecond).toInt(),
          ),
        )
      : item;
  app.library.movies = [for (final m in app.library.movies) stopped(m)];
  app.library.episodeItems = [
    for (final e in app.library.episodeItems) stopped(e),
  ];
}
