import 'package:flutter_test/flutter_test.dart';

import '../../../support/epub.dart';
import 'a_manga_as_with_a_page_then_a_double_page.dart';

/// Usage: Given a manga {'book-manga'} as {'epub'} read from right to left
///
/// Three pages, 200 × 300, in a file that says the book turns from right
/// to left: a comic's ComicInfo.xml, an EPUB's spine.
Future<void> aMangaAsReadFromRightToLeft(
  WidgetTester tester,
  String itemId,
  String format,
) async => giveManga(itemId, format, [
  for (final grey in [0x40, 0x80, 0xC0]) greyPng(200, 300, grey: grey),
], rightToLeft: true);
