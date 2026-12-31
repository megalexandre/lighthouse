import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/downloads/presentation/download_button.dart';
import 'package:lighthouse/features/downloads/presentation/group_download.dart';
import 'package:lighthouse/features/item/presentation/item_screen.dart';

import '../../support/app.dart';
import 'downloads.dart';

/// Usage: And I download all of it, {3} files
///
/// The series or the album on the page shown, until the whole of it is
/// here.
Future<void> iDownloadAllOfItFiles(WidgetTester tester, num files) async {
  final button = onScreen(ItemScreen, find.byKey(DownloadButton.button));
  await waitFor(tester, button);
  await tapOn(tester, button);
  final all = find.byKey(GroupDownloadSheet.allItem);
  await waitFor(tester, all);
  await tapOn(tester, all);
  await waitFor(
    tester,
    find.descendant(of: button, matching: find.text('$files downloaded')),
  );
  expect(downloadsOf(tester).where((d) => d.done), hasLength(files));
}
