import 'dart:io';

import 'package:flutter/services.dart';

import 'log.dart';
import 'platform.dart';

/// How much room a disk has left: Dart has no call for it.
class DiskSpace {
  const DiskSpace();

  static const _device = MethodChannel('lighthouse/device');

  /// Bytes the app may still write in the folder [path] (or, while it does
  /// not exist, the nearest one above it that does); null when the system
  /// does not say.
  Future<int?> free(String path) async {
    var folder = Directory(path);
    while (!folder.existsSync() && folder.parent.path != folder.path) {
      folder = folder.parent;
    }
    try {
      if (onAndroid) {
        return await _device.invokeMethod<int>('freeSpace', folder.path);
      }
      if (!onLinux) return null;
      final result = await Process.run('df', [
        '--block-size=1',
        '--output=avail',
        folder.path,
      ]);
      return int.tryParse((result.stdout as String).trim().split('\n').last);
    } on Exception catch (e) {
      log.warning('storage', 'free space not known', e);
      return null;
    }
  }
}
