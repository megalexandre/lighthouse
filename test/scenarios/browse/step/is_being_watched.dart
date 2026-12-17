import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/models/user_item_data_dto.dart';

import 'world.dart';

/// Usage: And {'Episode 2'} is being watched
///
/// Half watched, so the server lists it to continue watching.
Future<void> isBeingWatched(WidgetTester tester, String name) async {
  app.library.resumeItems = [
    itemNamed(name)
        .copyWith(userData: const UserItemDataDto(playedPercentage: 50)),
  ];
}
