import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/core/licenses.dart';

/// The licenses the app adds to Flutter's license page (Settings → About):
/// each text is in the bundle and readable, as the page will read it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every bundled license loads as text', () async {
    for (final (packages, asset) in bundledLicenses) {
      // Flutter reads assets as UTF-8: one in another encoding (PDFium's
      // FreeType text came in Latin-1) breaks the whole page.
      final text = await rootBundle.loadString(asset);
      expect(text.trim(), isNotEmpty, reason: '$packages: $asset');
    }
  });

  test("the app's own is the repository's LICENSE", () {
    expect(
      File('assets/licenses/lighthouse.txt').readAsStringSync(),
      File('../LICENSE').readAsStringSync(),
    );
  });

  test('every license file is shown', () {
    final listed = {for (final (_, asset) in bundledLicenses) asset};
    final files = Directory('assets/licenses')
        .listSync(recursive: true)
        .whereType<File>()
        .map((f) => f.path)
        .where((path) => !path.endsWith('README.md'));
    expect(listed, containsAll(files));
  });

  test(
    "the AppImage's system libraries: one entry per source package",
    () async {
      final doc = Directory.systemTemp.createTempSync('doc');
      addTearDown(() => doc.deleteSync(recursive: true));
      File('${doc.path}/mpv/copyright')
        ..createSync(recursive: true)
        ..writeAsStringSync('mpv: GPL-2+');
      // Latin-1, as some Debian copyright files are.
      File('${doc.path}/ffmpeg/copyright')
        ..createSync(recursive: true)
        ..writeAsBytesSync([...'FFmpeg: LGPL-2.1+, '.codeUnits, 0xe9]);
      Directory('${doc.path}/empty').createSync();

      final entries = await systemLibraryLicenses(doc).toList();

      expect([for (final e in entries) e.packages.single], ['ffmpeg', 'mpv']);
      final texts = [
        for (final e in entries) e.paragraphs.map((p) => p.text).join(),
      ];
      expect(texts.first, startsWith('FFmpeg: LGPL-2.1+'));
      expect(texts.last, 'mpv: GPL-2+');
    },
  );

  test('outside the AppImage: no system library licenses', () async {
    final missing = Directory('${Directory.systemTemp.path}/no-such-doc-dir');
    expect(await systemLibraryLicenses(missing).toList(), isEmpty);
  });
}
