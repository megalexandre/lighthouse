import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/downloads/presentation/download_button.dart';
import 'package:lighthouse/features/item/presentation/item_screen.dart';

import '../../support/app.dart';
import 'downloads.dart';

/// Usage: And I download it
///
/// The item on the page shown, until the whole of it is here.
Future<void> iDownloadIt(WidgetTester tester) async {
  final button = onScreen(ItemScreen, find.byKey(DownloadButton.button));
  await waitFor(tester, button);
  await tapOn(tester, button);
  await waitFor(
    tester,
    find.descendant(of: button, matching: find.text('Downloaded')),
  );
  expect(downloadsOf(tester).every((d) => d.done), isTrue);
}
