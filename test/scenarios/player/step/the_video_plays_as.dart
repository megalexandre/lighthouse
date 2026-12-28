import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/models/playback_report.dart';

import 'world.dart';

/// Usage: And the video plays as {'a transcode'}
///
/// Or as {'it is'}: what the server was told of the playback.
Future<void> theVideoPlaysAs(WidgetTester tester, String how) async {
  expect(app.playback.started.last.playMethod, switch (how) {
    'it is' => PlayMethod.directPlay,
    'a transcode' => PlayMethod.transcode,
    _ => throw ArgumentError(how),
  });
}
