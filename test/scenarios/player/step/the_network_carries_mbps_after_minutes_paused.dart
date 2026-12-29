import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/streaming/domain/bitrate.dart';

import 'world.dart';

/// Usage: When the network carries {100} Mbps after {2} minutes paused
///
/// And plays on.
Future<void> theNetworkCarriesMbpsAfterMinutesPaused(
  WidgetTester tester,
  num mbps,
  num minutes,
) async {
  app.engine.buffered(const Duration(minutes: 5));
  await app.engine.pause();
  for (var i = 0; i < minutes * 60; i++) {
    await tester.pump(const Duration(seconds: 1));
  }
  app.network.speed = Bitrate((mbps * 1000000).toInt());
  await app.engine.play();
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}
