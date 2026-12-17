import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';

import 'app.dart';
import 'core/config.dart';
import 'core/input_kind.dart';
import 'core/licenses.dart';
import 'core/log.dart';
import 'core/platform.dart';
import 'core/theme/theme_catalog.dart';
import 'features/reader/data/voice_note.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!onWeb) {
    try {
      await log.openFile(await appLogDirectory());
    } on FileSystemException catch (e) {
      // No log file (read-only home?): the console still gets every line.
      log.warning('app', 'cannot write the log file', e);
    }
  }
  log.info('app', '$clientName $appVersion starting; log: ${log.file?.path}');

  // Errors nothing caught: logged, then the default handling.
  final flutterError = FlutterError.onError;
  FlutterError.onError = (details) {
    log.error('flutter', details.exceptionAsString(), null, details.stack);
    flutterError?.call(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    log.error('app', 'uncaught error', error, stack);
    return false;
  };

  MediaKit.ensureInitialized();
  registerBundledLicenses(rootBundle);
  // Read before the first frame, so it already has its theme.
  final themes = await loadBuiltInThemes(rootBundle);
  final television = await isTelevision();
  if (television) log.info('app', 'on a TV: driven by its remote');
  final microphone = await hasMicrophone();
  runApp(
    ProviderScope(
      retry: noAutomaticRetry,
      overrides: [
        builtInThemesProvider.overrideWithValue(themes),
        televisionProvider.overrideWithValue(television),
        microphoneProvider.overrideWithValue(microphone),
      ],
      child: const LighthouseApp(),
    ),
  );
}
