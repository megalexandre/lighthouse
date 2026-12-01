import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/player/presentation/player_screen.dart';

/// Usage: Then the seek bar is {'under'} the buttons
///
/// 'under' (along the bottom edge) or 'above', against the play button's
/// row.
Future<void> theSeekBarIsTheButtons(WidgetTester tester, String where) async {
  final bar = tester.getRect(find.byKey(PlayerScreen.seekBar));
  final play = tester.getRect(find.byKey(PlayerScreen.playPauseButton));
  switch (where) {
    case 'under':
      expect(bar.top, greaterThanOrEqualTo(play.bottom));
    case 'above':
      expect(bar.bottom, lessThanOrEqualTo(play.top));
    default:
      throw ArgumentError.value(where, 'where', "'under' or 'above'");
  }
}
