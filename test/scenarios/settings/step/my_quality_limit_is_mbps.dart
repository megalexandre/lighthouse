import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/streaming/domain/bitrate.dart';
import 'package:lighthouse/features/streaming/domain/quality_choice.dart';

import 'world.dart';

/// Usage: And my quality limit is {4} Mbps
Future<void> myQualityLimitIsMbps(WidgetTester tester, num mbps) async {
  app.settings.choice = LimitedQuality(Bitrate((mbps * 1000000).toInt()));
}
