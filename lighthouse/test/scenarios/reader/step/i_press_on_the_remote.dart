import 'package:flutter_test/flutter_test.dart';

import '../../../support/remote.dart';

/// Usage: When I press {'Center'} on the remote
///
/// One of `remoteKeys` (Up, Down, Left, Right, Center, Play/Pause, Fast
/// forward, Rewind), or Back.
Future<void> iPressOnTheRemote(WidgetTester tester, String key) =>
    pressOnTheRemote(tester, key);
