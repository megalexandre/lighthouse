import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/streaming/domain/bitrate.dart';
import 'package:lighthouse/features/streaming/domain/quality_choice.dart';

import 'world.dart';

/// Usage: Then this device keeps the quality at {'2 Mbps'}
///
/// Not the server: Jellyfin keeps no such setting per user.
Future<void> thisDeviceKeepsTheQualityAt(
  WidgetTester tester,
  String quality,
) async {
  expect(app.settings.choice, switch (quality) {
    'Automatic' => const AutomaticQuality(),
    'Maximum' => const MaximumQuality(),
    _ => LimitedQuality(Bitrate(int.parse(quality.split(' ').first) * 1000000)),
  });
}
