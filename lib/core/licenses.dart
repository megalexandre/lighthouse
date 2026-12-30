import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'platform.dart';

/// The licenses Flutter's license page cannot find by itself (it lists the
/// Dart packages and the engine), each the asset holding its text
/// (assets/licenses/README.md says where each comes from).
const bundledLicenses = <(List<String>, String)>[
  (['Lighthouse'], 'assets/licenses/lighthouse.txt'),
  (['Noto Sans', 'Noto Sans Mono'], 'assets/fonts/OFL.txt'),
  (['Inter'], 'assets/fonts/Inter-OFL.txt'),
  (['Literata'], 'assets/fonts/Literata-OFL.txt'),
  (['Atkinson Hyperlegible'], 'assets/fonts/AtkinsonHyperlegible-OFL.txt'),
  (['hls.js'], 'assets/licenses/hls.js.txt'),
  (['PDFium'], 'assets/licenses/pdfium/pdfium.txt'),
  (['PDFium binaries'], 'assets/licenses/pdfium/pdfium-binaries.txt'),
  // What PDFium is built with.
  (['Abseil'], 'assets/licenses/pdfium/abseil.txt'),
  (['Anti-Grain Geometry'], 'assets/licenses/pdfium/agg23.txt'),
  (['dragonbox'], 'assets/licenses/pdfium/dragonbox-Apache2-LLVM.txt'),
  (['dragonbox'], 'assets/licenses/pdfium/dragonbox-Boost.txt'),
  (['fast_float'], 'assets/licenses/pdfium/fast_float.txt'),
  (['FreeType'], 'assets/licenses/pdfium/freetype.txt'),
  (['HarfBuzz'], 'assets/licenses/pdfium/harfbuzz.txt'),
  (['Highway'], 'assets/licenses/pdfium/highway.txt'),
  (['ICU'], 'assets/licenses/pdfium/icu.txt'),
  (['Little CMS'], 'assets/licenses/pdfium/lcms.txt'),
  (['libjpeg-turbo'], 'assets/licenses/pdfium/libjpeg_turbo.md'),
  (['libjpeg-turbo'], 'assets/licenses/pdfium/libjpeg_turbo.ijg'),
  (['OpenJPEG'], 'assets/licenses/pdfium/libopenjpeg.txt'),
  (['libpng'], 'assets/licenses/pdfium/libpng.txt'),
  (['LLVM libc'], 'assets/licenses/pdfium/llvm-libc.txt'),
  (['simdutf'], 'assets/licenses/pdfium/simdutf.txt'),
  (['zlib'], 'assets/licenses/pdfium/zlib.txt'),
  // What the Android app plays media with (tool/android_sources.sh).
  (['mpv'], 'assets/licenses/android/mpv.txt'),
  (['mpv'], 'assets/licenses/android/mpv-lgpl-2.1.txt'),
  (['FFmpeg'], 'assets/licenses/android/ffmpeg.md'),
  (['FFmpeg'], 'assets/licenses/android/ffmpeg-lgpl-3.txt'),
  (['Mbed TLS'], 'assets/licenses/android/mbedtls.txt'),
  (['dav1d'], 'assets/licenses/android/dav1d.txt'),
  (['libxml2'], 'assets/licenses/android/libxml2.txt'),
  (['libass'], 'assets/licenses/android/libass.txt'),
  (['FreeType'], 'assets/licenses/android/freetype.txt'),
  (['FriBidi'], 'assets/licenses/android/fribidi.txt'),
  (['HarfBuzz'], 'assets/licenses/android/harfbuzz.txt'),
  (
    ['media-kit-android-helper'],
    'assets/licenses/android/media-kit-android-helper.txt',
  ),
  (
    ['libmpv-android-video-build'],
    'assets/licenses/android/libmpv-android-video-build.txt',
  ),
];

/// Adds [bundledLicenses] to the license page (Settings → About), once,
/// and in the AppImage those of the system libraries it carries. Their
/// texts are read only when the page opens.
void registerBundledLicenses(AssetBundle bundle) {
  if (_registered) return;
  _registered = true;
  LicenseRegistry.addLicense(() async* {
    for (final (packages, asset) in bundledLicenses) {
      yield LicenseEntryWithLineBreaks(
        packages,
        await bundle.loadString(asset),
      );
    }
    final appDir = onLinux ? Platform.environment['APPDIR'] : null;
    if (appDir != null) {
      yield* systemLibraryLicenses(
        Directory('$appDir/usr/share/lighthouse/licenses'),
      );
    }
  });
}

/// The licenses of the Ubuntu libraries the AppImage carries (libmpv,
/// FFmpeg...): `<source package>/copyright` under [licenses], as
/// tool/appimage_sources.sh puts them there. None when it is missing.
Stream<LicenseEntry> systemLibraryLicenses(Directory licenses) async* {
  if (!await licenses.exists()) return;
  final packages = await licenses.list().where((e) => e is Directory).toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final package in packages) {
    final copyright = File('${package.path}/copyright');
    if (!await copyright.exists()) continue;
    // Not every package's file is UTF-8: one that is not must not break
    // the whole page.
    final text = utf8.decode(
      await copyright.readAsBytes(),
      allowMalformed: true,
    );
    yield LicenseEntryWithLineBreaks([
      package.uri.pathSegments.lastWhere((s) => s.isNotEmpty),
    ], text);
  }
}

// The registry is global: a second call (a test, a hot restart) would list
// every license twice.
bool _registered = false;
