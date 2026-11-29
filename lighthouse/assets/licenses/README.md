# Licenses shown in the app

Settings → About → Open source licenses (`lib/core/licenses.dart`). The
Dart packages and the Flutter engine (CanvasKit too) are listed by Flutter
itself; these are what it cannot find:

- `lighthouse.txt`: the app's own license, a copy of `../../../LICENSE`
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

The fonts' licenses are the OFL files in `assets/fonts/`. The libraries the
desktop and Android builds bundle (mpv, FFmpeg...) come with those builds'
own notices.
