import 'package:flutter_test/flutter_test.dart';

import '../../../support/remote.dart';

/// Usage: When I hold {'Center'} on the remote for {2} seconds
///
/// One of `remoteKeys`, repeating as Android sends a key held, then let
/// go.
Future<void> iHoldOnTheRemoteForSeconds(
  WidgetTester tester,
  String key,
  num seconds,
) => holdOnTheRemote(
  tester,
  key,
  long: Duration(milliseconds: (seconds * 1000).round()),
);
