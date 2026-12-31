import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/downloads/application/downloads_providers.dart';
import 'package:lighthouse/features/downloads/data/download_store.dart';

import '../../support/app.dart';
import 'downloads.dart';

/// Usage: Then nothing is left on this device
Future<void> nothingIsLeftOnThisDevice(WidgetTester tester) async {
  await waitUntil(
    tester,
    () => downloadsOf(tester).isEmpty,
    reason: 'the list to empty',
  );
  final owner = containerOf(tester).read(downloadsOwnerProvider)!;
  final root = await containerOf(tester).read(downloadsFolderProvider)();
  final folder = Directory(
    '${root.path}/${downloadKey([owner.serverId, owner.userId])}',
  );
  await waitUntil(
    tester,
    () =>
        !folder.existsSync() ||
        folder.listSync(recursive: true).whereType<File>().isEmpty,
    reason: 'the files to go',
  );
}
