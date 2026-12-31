import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/downloads/application/local_media.dart';
import 'package:lighthouse/features/reader/data/book_source.dart';

import 'downloads.dart';

/// Usage: Then the book is on this device
///
/// Whole, and where the reader looks first.
Future<void> theBookIsOnThisDevice(WidgetTester tester) async {
  final download = downloadsOf(tester).single;
  final source = await containerOf(tester)
      .read(localMediaProvider)
      .book(download.id);
  expect(source, isA<BookFile>());
  expect(File((source! as BookFile).path).lengthSync(), download.size);
}
