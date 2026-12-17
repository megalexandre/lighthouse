import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: When I drag the episodes up by {1.6} rows
///
/// On the side panel's wheel, slowly (see [dragEpisodes]).
Future<void> iDragTheEpisodesUpByRows(WidgetTester tester, num rows) =>
    dragEpisodes(tester, rows, up: true);
