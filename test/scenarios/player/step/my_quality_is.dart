import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/streaming/domain/bitrate.dart';
import 'package:lighthouse/features/streaming/domain/quality_choice.dart';

import 'world.dart';

/// Usage: And my quality is {'4 Mbps'}
Future<void> myQualityIs(WidgetTester tester, String quality) async {
  app.settings.choice = switch (quality) {
    'Automatic' => const AutomaticQuality(),
    'Maximum' => const MaximumQuality(),
    _ => LimitedQuality(Bitrate(int.parse(quality.split(' ').first) * 1000000)),
  };
}
