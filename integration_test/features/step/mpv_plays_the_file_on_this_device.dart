import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../support/app.dart';
import '../../support/player.dart';

/// Usage: Then mpv plays the file on this device
///
/// Its position moves, too: the file is whole and mpv can read it.
Future<void> mpvPlaysTheFileOnThisDevice(WidgetTester tester) async {
  final url = playerSession(tester).plan.url;
  expect(url.scheme, 'file');
  expect(File.fromUri(url).existsSync(), isTrue);
  final engine = mpvEngine(tester);
  expect(await engine.mpvProperty('path'), endsWith(url.toFilePath()));
  await waitUntil(
    tester,
    () => engine.position > const Duration(milliseconds: 500),
    reason: 'the file to play',
  );
}
