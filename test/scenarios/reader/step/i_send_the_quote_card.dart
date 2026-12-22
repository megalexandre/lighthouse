import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/share_quote_dialog.dart';

import 'world.dart';

/// Usage: When I send the quote card
///
/// Its main button: Share (Android, a browser) or Save image (Linux).
Future<void> iSendTheQuoteCard(WidgetTester tester) async {
  await tester.tap(find.byKey(ShareQuoteDialog.sendButton));
  // The card is drawn and encoded as a PNG by the engine, off the fake
  // clock: real time passes until it reaches the sharer.
  for (var i = 0; i < 50 && app.quoteSharer.sent.isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}
