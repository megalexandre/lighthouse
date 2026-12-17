import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: When the server says which episode is next
///
/// After [theServerIsSlowToSayWhichEpisodeIsNext].
Future<void> theServerSaysWhichEpisodeIsNext(WidgetTester tester) async {
  app.library.held.remove('nextUpOf')!.complete();
  await tester.pumpAndSettle();
}
