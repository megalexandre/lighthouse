import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/log.dart';

/// The reader's faces that only an EPUB uses, loaded the first time one asks
/// for them rather than at start: on the web the engine downloads every font
/// in pubspec.yaml's `fonts:` before the app runs, and these are 1.5 MB that
/// most visits never draw. Bundled as plain assets (pubspec.yaml) and
/// registered under the same family names, so a [TextStyle] names them as
/// it would any other face.
class ReaderFonts {
  /// Each family's files; the engine reads weight and style from the files.
  static const assets = {
    'Literata': [
      'assets/fonts/Literata-Regular.ttf',
      'assets/fonts/Literata-Italic.ttf',
      'assets/fonts/Literata-Bold.ttf',
      'assets/fonts/Literata-BoldItalic.ttf',
    ],
    'Atkinson Hyperlegible': [
      'assets/fonts/AtkinsonHyperlegible-Regular.ttf',
      'assets/fonts/AtkinsonHyperlegible-Italic.ttf',
      'assets/fonts/AtkinsonHyperlegible-Bold.ttf',
      'assets/fonts/AtkinsonHyperlegible-BoldItalic.ttf',
    ],
  };

  final _loads = <String, Future<void>>{};

  /// Completes once [family] can be drawn: at once for a family loaded at
  /// start (pubspec.yaml) or one the system resolves. A face that fails to
  /// load is logged, and text falls back to another; a later call tries it
  /// again.
  Future<void> load(String family) {
    final files = assets[family];
    if (files == null) return Future.value();
    return _loads[family] ??= _load(family, files);
  }

  Future<void> _load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(rootBundle.load(file));
    }
    try {
      await loader.load();
      log.info('reader', 'face $family loaded');
    } on Object catch (e) {
      unawaited(_loads.remove(family));
      log.warning('reader', 'face $family not loaded', e);
    }
  }
}

/// One for the app, so each face is loaded once (tests swap in their own).
final readerFontsProvider = Provider<ReaderFonts>((_) => ReaderFonts());
