import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/models/user_item_data_dto.dart';

import 'world.dart';

/// Usage: Given {'Episode 1'} is watched
Future<void> isWatched(WidgetTester tester, String name) async {
  app.library.episodeItems = [
    for (final e in app.library.episodeItems)
      e.name == name
          ? e.copyWith(userData: const UserItemDataDto(played: true))
          : e,
  ];
  final episode = movieNamed(name);
  letDownloadPart(episode, app.downloadSource.sizes[episode.id]!);
}
