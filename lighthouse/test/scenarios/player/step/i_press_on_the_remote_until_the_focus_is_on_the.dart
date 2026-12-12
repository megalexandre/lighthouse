import 'package:flutter_test/flutter_test.dart';

import '../../../support/remote.dart';
import 'world.dart';

/// Usage: When I press {'Right'} on the remote until the focus is on the {'lock'}
///
/// One of `remoteKeys`, again and again (ten times at most) until one of
/// [buttons] has the focus.
Future<void> iPressOnTheRemoteUntilTheFocusIsOnThe(
  WidgetTester tester,
  String key,
  String name,
) async {
  for (var i = 0; i < 10 && !focusIsOn(name); i++) {
    await pressOnTheRemote(tester, key, samsung: app.device?.samsung ?? false);
  }
  expect(focusIsOn(name), isTrue, reason: 'focused: ${focusedLabels()}');
}
