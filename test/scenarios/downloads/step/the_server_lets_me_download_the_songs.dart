import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes.dart';
import 'world.dart';

/// Usage: Given the server lets me download the songs
Future<void> theServerLetsMeDownloadTheSongs(WidgetTester tester) async {
  for (final track in TestItems.tracks) {
    letDownloadPart(track, 4000000);
  }
}
