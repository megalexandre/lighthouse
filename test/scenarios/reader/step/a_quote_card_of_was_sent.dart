import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Then a {'story'} quote card of {'first'} was sent
///
/// One image, of that shape ('square' or 'story'), 1080 pixels wide,
/// with the passage's text beside it.
Future<void> aQuoteCardOfWasSent(
  WidgetTester tester,
  String format,
  String passage,
) async {
  final card = app.quoteSharer.sent.single;
  expect(card.name, endsWith('.png'));
  expect(card.name, startsWith('Test Novel '));
  expect(card.text, startsWith('“$passage”'));
  // A PNG's size is in its header (IHDR): width, then height.
  final header = ByteData.sublistView(card.png, 0, 24);
  expect(header.getUint32(12), 0x49484452, reason: 'not a PNG');
  expect(header.getUint32(16), 1080);
  expect(header.getUint32(20), format == 'story' ? 1920 : 1080);
}
