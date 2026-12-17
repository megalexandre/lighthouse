import 'package:flutter_test/flutter_test.dart';

import '../../../support/remote.dart';

/// Usage: When I hold {'Center'} on the remote
///
/// As long as a long press, then lets it go.
Future<void> iHoldOnTheRemote(WidgetTester tester, String key) =>
    holdOnTheRemote(tester, key);
