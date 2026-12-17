import 'package:flutter_test/flutter_test.dart';

import '../../../support/epub.dart';
import 'a_manga_as_with_a_page_then_a_double_page.dart';

/// Usage: Given a manga {'book-manga'} as {'cbz'} cut a little apart, then a double page
///
/// Five pages, as scans come: four single pages a few pixels apart (200,
/// 190, 210 and 200 wide, 300 high), then a double page, 400 × 300. The
/// book's single page is the median, 200 × 300.
Future<void> aMangaAsCutALittleApartThenADoublePage(
  WidgetTester tester,
  String itemId,
  String format,
) async => giveManga(itemId, format, [
  greyPng(200, 300),
  greyPng(190, 300, grey: 0x60),
  greyPng(210, 300, grey: 0xA0),
  greyPng(200, 300, grey: 0x70),
  greyPng(400, 300, grey: 0x40),
]);
