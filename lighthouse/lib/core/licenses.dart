import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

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
];

/// Adds [bundledLicenses] to the license page (Settings → About), once.
/// Their texts are read only when the page opens.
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
  });
}

// The registry is global: a second call (a test, a hot restart) would list
// every license twice.
bool _registered = false;
