import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/models/base_item_dto.dart';
import 'package:lighthouse/router.dart';

import '../../../support/fakes.dart';

/// What the steps of a scenario share: the app with its fake server and what
/// is kept on the device. Made by `the app is signed in`, each scenario its
/// own.
late TestApp app;

/// The scenario's tester, for the hooks.
late WidgetTester tester;

const ticksPerSecond = 10000000;

BaseItemDto itemNamed(String name) => app.library.named(name);

/// Goes to [location] in the app as it runs.
Future<void> goTo(WidgetTester tester, String location) async {
  app.containerOf(tester).read(routerProvider).go(location);
  await tester.pumpAndSettle();
}
