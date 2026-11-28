// mpv's properties, which only the native players have: in a browser
// media_kit plays through a <video> element, which has none of them.
export 'mpv_native.dart' if (dart.library.js_interop) 'mpv_web.dart';
