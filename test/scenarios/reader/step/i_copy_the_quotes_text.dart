import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/share_quote_dialog.dart';

import 'world.dart';

/// Usage: When I copy the quote's text
///
/// Copy text, in the quote card's dialog; what it copies is kept in
/// [clipboard].
Future<void> iCopyTheQuotesText(WidgetTester tester) async {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'Clipboard.setData') {
        clipboard =
            (call.arguments as Map<Object?, Object?>)['text'] as String?;
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  await tester.tap(find.byKey(ShareQuoteDialog.copyButton));
  await tester.pumpAndSettle();
}
