import 'package:flutter_test/flutter_test.dart';

import '../../../support/remote.dart';
import 'world.dart';

/// Usage: When I press {'Center'} on the remote
///
/// One of `remoteKeys` (Up, Down, Left, Right, Center, Play/Pause, Play,
/// Pause, Stop, Fast forward, Rewind, Menu), or Back.
Future<void> iPressOnTheRemote(WidgetTester tester, String key) =>
    pressOnTheRemote(tester, key, samsung: app.device?.samsung ?? false);
