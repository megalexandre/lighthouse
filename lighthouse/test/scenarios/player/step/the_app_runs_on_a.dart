import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes.dart';
import 'world.dart';

/// Usage: Given the app runs on a {'phone'}
///
/// One of [TestDevice]: 'phone', 'phone on its side', 'tablet on its side'
/// (Android, with touch) or 'TV' (Android, with a remote). In Prime (the
/// phone and TV layouts' only theme); the app opens on it on the first
/// `When`.
Future<void> theAppRunsOnA(WidgetTester tester, String device) async {
  app.runOn(TestDevice.called(device));
}
