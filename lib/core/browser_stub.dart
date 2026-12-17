import 'dart:typed_data';

import 'storage.dart';
import 'window.dart';

Never _browserOnly() => throw UnsupportedError('only in a browser');

/// See browser_web.dart.
KeyValueStore browserStore(String area) => _browserOnly();

/// See browser_web.dart.
BlobStore browserBlobs(String name) => _browserOnly();

/// See browser_web.dart.
String browserName() => _browserOnly();

/// See browser_web.dart.
String? browserPageMeta(String name) => _browserOnly();

/// See browser_web.dart.
Future<Uint8List> browserFetchBytes(String url) => _browserOnly();

/// See browser_web.dart.
String browserObjectUrl(Uint8List bytes, String type) => _browserOnly();

/// See browser_web.dart.
void browserRevokeUrl(String url) => _browserOnly();

/// See browser_web.dart.
AppWindow browserWindow() => _browserOnly();
