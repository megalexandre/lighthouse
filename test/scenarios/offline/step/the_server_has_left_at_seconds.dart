import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/models/user_item_data_dto.dart';

import 'world.dart';

/// Usage: And the server has {'Test Movie'} left at {1200} seconds
///
/// Since it was downloaded.
Future<void> theServerHasLeftAtSeconds(
  WidgetTester tester,
  String name,
  num seconds,
) async {
  app.watch.has[itemNamed(name).id] = UserItemDataDto(
    playbackPositionTicks: seconds.toInt() * ticksPerSecond,
  );
}
