import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/core/ticks.dart';

import '../../support/app.dart';
import 'world.dart' as world;

/// Usage: And the server comes to have the place where I paused
///
/// Within a second of it, once the app has told it.
Future<void> theServerComesToHaveThePlaceWhereIPaused(
  WidgetTester tester,
) async {
  var ticks = 0;
  await waitUntil(
    tester,
    () => ticks > 0,
    reason: 'the server to hear of the place',
    poll: () async => ticks =
        (await world.userDataOf(world.item))['PlaybackPositionTicks'] as int,
  );
  expect(
    ticksToDuration(ticks).inSeconds,
    closeTo(world.pausedAt.inSeconds, 1),
  );
}
