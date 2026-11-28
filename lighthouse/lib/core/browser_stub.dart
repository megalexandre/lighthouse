import 'storage.dart';
import 'window.dart';

Never _browserOnly() => throw UnsupportedError('only in a browser');

/// See browser_web.dart.
KeyValueStore browserStore(String area) => _browserOnly();

/// See browser_web.dart.
String browserName() => _browserOnly();

/// See browser_web.dart.
AppWindow browserWindow() => _browserOnly();
