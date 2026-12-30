# Licenses shown in the app

Settings → About → Open source licenses (`lib/core/licenses.dart`). The
Dart packages and the Flutter engine (CanvasKit too) are listed by Flutter
itself; these are what it cannot find:

- `lighthouse.txt`: the app's own license, a copy of `../../LICENSE`
  (GPL-3.0-or-later). `test/core/licenses_test.dart` checks they are the same.
- `hls.js.txt`: hls.js 1.4.10, which media_kit plays HLS with in a
  browser (`third_party/media_kit/assets/web/hls1.4.10.js`). Its LICENSE
  (github.com/video-dev/hls.js, tag v1.4.10), then the Apache License 2.0
  it names.
- `pdfium/`: PDFium and the libraries built into it, the book reader's
  PDF engine (pdfrx). From `licenses/` and `LICENSE` of
  pdfium-binaries chromium/8125, `pdfium-linux-x64.tgz`, sha256
  e1c3ce6e270cb5e0c20816b379ad9f2c1309972697c505f508de92bf5e7d6659 (the
  release and hash pdfium_dart 0.4.3 pins). `freetype.txt` comes in
  Latin-1, converted to UTF-8 (Flutter reads assets as UTF-8).
- `android/`: libmpv for Android and the libraries built into it, from
  media_kit_libs_android_video 1.3.8 (libmpv-android-video-build v1.1.7).
  Each project's license files as they are in the source that
  `tool/android_sources.sh` downloads; update them when its list changes.
  FFmpeg and mpv are built without their GPL parts there: LGPL v3 and
  v2.1 or later. The LGPL v3 adds to the GPL v3, which is `lighthouse.txt`.

The fonts' licenses are the OFL files in `assets/fonts/`. The libraries the
desktop build bundles (mpv, FFmpeg...) come with that build's own notices.
