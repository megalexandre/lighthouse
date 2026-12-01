import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/models/base_item_dto.dart';
import 'package:lighthouse/api/models/user_item_data_dto.dart';

import 'world.dart';

/// Usage: Given {'Episode 1'} was left at {30} seconds
///
/// A movie is then listed to continue watching. An episode is in progress
/// in its season and next up, with nothing of its series watched to the
/// end: the series counts as not watched.
Future<void> wasLeftAtSeconds(
  WidgetTester tester,
  String name,
  num seconds,
) async {
  BaseItemDto left(BaseItemDto i) => i.copyWith(
    userData: UserItemDataDto(
      playbackPositionTicks: (seconds * 10000000).toInt(),
    ),
  );
  final item = left(itemNamed(name));
  if (item.type == BaseItemKind.episode) {
    app.library
      ..nextUpItems = [item]
      ..episodeItems = [
        for (final e in app.library.episodeItems) e.name == name ? left(e) : e,
      ];
  } else {
    app.library.resumeItems = [item];
    changeMovie(name, left);
  }
}
