import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/streaming/domain/bitrate.dart';

import 'world.dart';

/// Usage: Given the network carries {100} Mbps and the videos take {10}
Future<void> theNetworkCarriesMbpsAndTheVideosTake(
  WidgetTester tester,
  num network,
  num videos,
) async {
  app.network.speed = Bitrate((network * 1000000).toInt());
  app.playback.bitrate = (videos * 1000000).toInt();
}
