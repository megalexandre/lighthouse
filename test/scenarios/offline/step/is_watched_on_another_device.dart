import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/models/user_item_data_dto.dart';

import 'world.dart';

/// Usage: And {'Test Movie'} is watched on another device
///
/// Later than here.
Future<void> isWatchedOnAnotherDevice(WidgetTester tester, String name) async {
  app.watch.has[itemNamed(name).id] = UserItemDataDto(
    playbackPositionTicks: 3000 * ticksPerSecond,
    lastPlayedDate: DateTime.now().add(const Duration(minutes: 5)),
  );
}
