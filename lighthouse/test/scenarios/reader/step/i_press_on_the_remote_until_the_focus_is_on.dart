import 'package:flutter_test/flutter_test.dart';

import '../../../support/remote.dart';
import 'world.dart';

/// Usage: When I press {'Right'} on the remote until the focus is on {'Display'}
///
/// One of `remoteKeys`, again and again (ten times at most) until the
/// control with the focus shows that text or tip.
Future<void> iPressOnTheRemoteUntilTheFocusIsOn(
  WidgetTester tester,
  String key,
  String name,
) async {
  for (var i = 0; i < 10 && !focusedLabels().contains(name); i++) {
    await pressOnTheRemote(tester, key, samsung: app.device?.samsung ?? false);
  }
  expect(focusedLabels(), contains(name));
}
