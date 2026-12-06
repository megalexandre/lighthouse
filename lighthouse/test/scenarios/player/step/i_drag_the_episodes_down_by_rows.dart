import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: When I drag the episodes down by {0.3} rows
///
/// On the side panel's wheel, slowly (see [dragEpisodes]).
Future<void> iDragTheEpisodesDownByRows(WidgetTester tester, num rows) =>
    dragEpisodes(tester, rows, up: false);
