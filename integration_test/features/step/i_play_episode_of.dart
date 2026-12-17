import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/item/presentation/item_screen.dart';
import 'package:lighthouse/features/player/presentation/player_screen.dart';

import '../../support/app.dart';
import 'navigation.dart';
import 'world.dart' as world;

/// Usage: When I play episode {'Test Show S01E01'} of {'Test Show'}
///
/// Home → Shows → the show → the episode, listed on the show's page (a tap
/// plays it).
Future<void> iPlayEpisodeOf(
  WidgetTester tester,
  String episode,
  String show,
) async {
  await openFromLibrary(tester, 'Shows', show);
  // Listed as "1. Test Show S01E01".
  final row = onScreen(ItemScreen, find.textContaining(episode));
  await waitFor(tester, row);
  await tapOn(tester, row.first);
  world.item = episode;
  await waitFor(tester, find.byKey(PlayerScreen.positionText));
}
