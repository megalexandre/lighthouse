import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/item/presentation/item_screen.dart';
import 'package:lighthouse/features/player/presentation/player_screen.dart';

import '../../support/app.dart';

/// Usage: And I play what I downloaded
///
/// Play, on its page.
Future<void> iPlayWhatIDownloaded(WidgetTester tester) async {
  await tapOn(tester, onScreen(ItemScreen, find.byKey(ItemScreen.playButton)));
  await waitFor(tester, find.byKey(PlayerScreen.positionText));
}
