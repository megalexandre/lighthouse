import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/player/presentation/player_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Usage: Then the time left reads {'−9:30'}
///
/// At the seek bar's right end.
Future<void> theTimeLeftReads(WidgetTester tester, String text) async {
  // The time runs on streams: one more frame for the last position.
  await tester.pump();
  expect(
    tester.widget<Text>(find.byKey(PlayerScreen.remainingText)).data,
    text,
  );
}
