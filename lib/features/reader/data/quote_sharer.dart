import 'dart:io' as io;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/platform.dart';

/// What sharing a quote card does where the app runs.
enum QuoteShareKind {
  /// The system's share sheet (Android), or the browser's (a download where
  /// it takes no files).
  share,

  /// Linux has no share sheet: the image goes to the pictures folder.
  save,
}

/// Sends a quote card's image out of the app.
abstract class QuoteSharer {
  QuoteShareKind get kind;

  /// Shares [png] (with [text], for the apps that take text too) or saves
  /// it as [name]. Returns the folder it was saved in; null when shared.
  Future<String?> send({
    required Uint8List png,
    required String name,
    required String text,
  });
}

final quoteSharerProvider = Provider<QuoteSharer>((_) => SystemQuoteSharer());

class SystemQuoteSharer implements QuoteSharer {
  @override
  QuoteShareKind get kind =>
      onLinux ? QuoteShareKind.save : QuoteShareKind.share;

  @override
  Future<String?> send({
    required Uint8List png,
    required String name,
    required String text,
  }) async {
    if (kind == QuoteShareKind.save) {
      final folder = io.Directory('${(await _pictures()).path}/Lighthouse');
      await folder.create(recursive: true);
      await io.File('${folder.path}/$name').writeAsBytes(png, flush: true);
      return folder.path;
    }
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(png, mimeType: 'image/png', name: name)],
        fileNameOverrides: [name],
        text: text,
        downloadFallbackEnabled: true,
        mailToFallbackEnabled: false,
      ),
    );
    return null;
  }

  /// The user's pictures folder, as the desktop names it (it is translated:
  /// "Imagens" in Portuguese).
  static Future<io.Directory> _pictures() async {
    final home = io.Platform.environment['HOME'] ?? '.';
    try {
      final found = await io.Process.run('xdg-user-dir', ['PICTURES']);
      final path = (found.stdout as String).trim();
      // xdg-user-dir answers the home folder for a folder not set up.
      if (found.exitCode == 0 && path.isNotEmpty && path != home) {
        return io.Directory(path);
      }
    } on io.ProcessException {
      // Not installed: the usual name.
    }
    return io.Directory('$home/Pictures');
  }
}

/// A file name for [title]'s card made at [now]: no characters a file
/// system refuses, and the time, so cards never overwrite one another.
String quoteFileName(String title, DateTime now) {
  var safe = title
      .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (safe.length > 60) safe = safe.substring(0, 60).trim();
  if (safe.isEmpty) safe = 'Lighthouse';
  String two(int n) => n.toString().padLeft(2, '0');
  final stamp =
      '${now.year}-${two(now.month)}-${two(now.day)} '
      '${two(now.hour)}${two(now.minute)}${two(now.second)}';
  return '$safe $stamp.png';
}
