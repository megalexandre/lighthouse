import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/application/reader_preferences.dart';
import 'package:lighthouse/features/reader/data/reader_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every file of a face loaded on first use is in the bundle', () async {
    for (final file in ReaderFonts.assets.values.expand((f) => f)) {
      final bytes = await rootBundle.load(file);
      expect(bytes.lengthInBytes, greaterThan(0), reason: file);
    }
  });

  test('loads each reader face once, and the others at once', () async {
    final fonts = ReaderFonts();
    for (final font in ReaderFont.values) {
      await fonts.load(font.family);
    }
    expect(identical(fonts.load('Literata'), fonts.load('Literata')), isTrue);
    await fonts.load('Noto Sans'); // in pubspec.yaml: nothing to load
  });
}
