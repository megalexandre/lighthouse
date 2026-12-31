import 'package:flutter_test/flutter_test.dart';

import '../../support/app.dart';
import 'world.dart';

/// Usage: Then the server comes to keep page {2} of {'Test Comic'}
///
/// Once the app has told it; 10000 ticks a page, from 0.
Future<void> theServerComesToKeepPageOf(
  WidgetTester tester,
  num page,
  String name,
) async {
  final wanted = (page.toInt() - 1) * 10000;
  Object? kept;
  await waitUntil(
    tester,
    () => kept == wanted,
    reason: 'the server to keep page $page of "$name"',
    poll: () async => kept = (await userDataOf(name))['PlaybackPositionTicks'],
  );
}
