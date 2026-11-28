// What only a browser has. The app imports this file, which is the
// stand-in compiled outside the browser; browser_web.dart is the real one.
// Nothing here is called unless onWeb.
export 'browser_stub.dart' if (dart.library.js_interop) 'browser_web.dart';
