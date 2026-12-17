import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/models/base_item_dto.dart';
import 'package:lighthouse/api/models/user_item_data_dto.dart';

import 'world.dart';

/// Usage: Given {'Test Movie'} is watched again, up to {30} seconds
///
/// Watched to the end once, so the server keeps it played; the place is
/// that of the second time (the server clears it at the end).
Future<void> isWatchedAgainUpToSeconds(
  WidgetTester tester,
  String name,
  num seconds,
) async {
  BaseItemDto again(BaseItemDto i) => i.copyWith(
    userData: UserItemDataDto(
      played: true,
      playedPercentage: 5,
      playbackPositionTicks: (seconds * 10000000).toInt(),
    ),
  );
  app.library.resumeItems = [again(itemNamed(name))];
  changeMovie(name, again);
}
