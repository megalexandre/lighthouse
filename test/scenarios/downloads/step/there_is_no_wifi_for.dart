import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/downloads/data/download_engine.dart';

import 'world.dart';

/// Usage: And there is no Wi-Fi for {'Test Movie'}
///
/// The engine holds it until there is.
Future<void> thereIsNoWifiFor(WidgetTester tester, String name) async {
  app.downloadEngine.say(DownloadWaiting(movieNamed(name).id, forWifi: true));
  await tester.pumpAndSettle();
}
