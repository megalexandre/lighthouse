import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: And the server lets me download the episodes, of {1} GB each
Future<void> theServerLetsMeDownloadTheEpisodesOfGbEach(
  WidgetTester tester,
  num gigabytes,
) async {
  for (final episode in app.library.episodeItems) {
    letDownloadPart(episode, bytes(gigabytes));
  }
}
