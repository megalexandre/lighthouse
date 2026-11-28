import 'dart:io' as io;

import 'package:flutter/foundation.dart';

// dart:io's Platform throws in a browser: the app asks here instead. The
// web check comes first, so the browser never reaches dart:io. Unlike
// defaultTargetPlatform, these say where the app really runs (flutter test
// passes for Android there, on a Linux machine).

/// In a browser.
const onWeb = kIsWeb;

/// The Android app.
bool get onAndroid => !kIsWeb && io.Platform.isAndroid;

/// The Linux desktop app.
bool get onLinux => !kIsWeb && io.Platform.isLinux;
