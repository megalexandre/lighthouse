import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../../../core/disk_space.dart';
import '../../../core/failure.dart';
import '../../../core/log.dart';
import 'download.dart';

/// Where one user's downloads are kept. Writing throws a [StorageFailure].
abstract interface class DownloadStore {
  /// Every download here, in no order.
  Future<List<Download>> load();

  /// Keeps what is known of [download] (not its files).
  Future<void> save(Download download);

  /// Removes the download [id] with all its files.
  Future<void> remove(String id);

  /// Keeps [bytes] beside the download [id]: a picture, a subtitle.
  Future<void> writeExtra(String id, String name, Uint8List bytes);
  Future<Uint8List?> readExtra(String id, String name);

  /// Where the file [name] of [id] is, or is to be.
  Future<Uri> locate(String id, String name);

  /// The size of the file [name] of [id]; null when it is not there.
  Future<int?> sizeOf(String id, String name);
  Future<void> removeFile(String id, String name);

  /// Bytes free where downloads go; null when the system does not say.
  Future<int?> freeSpace();
}

/// A name for [parts] (ids) in a path. Ids come from the server, so they are
/// never put in a path as they are (see `bookCacheFile`): encoded, they can
/// be neither a separator nor `..`.
String downloadKey(List<String> parts) =>
    base64Url.encode(utf8.encode(parts.join('\n')));

/// On disk: a folder per download, in a folder per server and user. Its
/// `item.json` says what it is; there is no list of them all to get out of
/// step with the folders.
class FileDownloadStore implements DownloadStore {
  FileDownloadStore(
    this._root, {
    required this.serverId,
    required this.userId,
    this.space = const DiskSpace(),
  });

  /// The app's downloads folder, every user's.
  final Future<Directory> Function() _root;
  final String serverId;
  final String userId;
  final DiskSpace space;

  static const _about = 'item.json';

  Future<Directory> _mine() async =>
      Directory('${(await _root()).path}/${downloadKey([serverId, userId])}');

  Future<File> _file(String id, String name) async {
    if (!RegExp(r'^[A-Za-z0-9_-][A-Za-z0-9_=.-]*$').hasMatch(name)) {
      throw ArgumentError.value(name, 'name');
    }
    return File('${(await _mine()).path}/${downloadKey([id])}/$name');
  }

  @override
  Future<List<Download>> load() async {
    final mine = await _mine();
    final found = <Download>[];
    try {
      if (!mine.existsSync()) return found;
      await for (final entry in mine.list()) {
        if (entry is! Directory) continue;
        final download = await _read(File('${entry.path}/$_about'));
        if (download != null) found.add(download);
      }
    } on FileSystemException catch (e) {
      log.warning('downloads', 'cannot list the downloads', e);
    }
    return found;
  }

  Future<Download?> _read(File file) async {
    try {
      final download = Download.fromJson(jsonDecode(await file.readAsString()));
      if (download == null) log.warning('downloads', 'unreadable: $file');
      return download;
    } on PathNotFoundException {
      return null; // Removed halfway: the next download of it writes over.
    } on Object catch (e) {
      log.warning('downloads', 'unreadable: $file', e);
      return null;
    }
  }

  @override
  Future<void> save(Download download) =>
      _write(download.id, _about, utf8.encode(jsonEncode(download.toJson())));

  @override
  Future<void> writeExtra(String id, String name, Uint8List bytes) =>
      _write(id, name, bytes);

  /// Written beside, then renamed over: a crash never leaves half a file.
  Future<void> _write(String id, String name, List<int> bytes) async {
    final file = await _file(id, name);
    final part = File('${file.path}.new');
    try {
      await file.parent.create(recursive: true);
      await part.writeAsBytes(bytes, flush: true);
      await part.rename(file.path);
    } on FileSystemException catch (e) {
      throw StorageFailure(e.message, target: StorageTarget.disk);
    }
  }

  @override
  Future<Uint8List?> readExtra(String id, String name) async {
    final file = await _file(id, name);
    try {
      return await file.readAsBytes();
    } on FileSystemException {
      return null;
    }
  }

  @override
  Future<void> remove(String id) async {
    final folder = (await _file(id, _about)).parent;
    try {
      // First what makes it a download: stopped halfway, the rest is no
      // longer listed.
      final about = File('${folder.path}/$_about');
      if (about.existsSync()) await about.delete();
      if (folder.existsSync()) await folder.delete(recursive: true);
    } on FileSystemException catch (e) {
      log.warning('downloads', 'cannot remove a download', e);
      throw StorageFailure(e.message, target: StorageTarget.disk);
    }
  }

  @override
  Future<Uri> locate(String id, String name) async =>
      (await _file(id, name)).absolute.uri;

  @override
  Future<int?> sizeOf(String id, String name) async {
    final file = await _file(id, name);
    try {
      return file.existsSync() ? await file.length() : null;
    } on FileSystemException {
      return null;
    }
  }

  @override
  Future<void> removeFile(String id, String name) async {
    final file = await _file(id, name);
    try {
      if (file.existsSync()) await file.delete();
    } on FileSystemException catch (e) {
      log.warning('downloads', 'cannot remove a file', e);
    }
  }

  @override
  Future<int?> freeSpace() async => space.free((await _root()).path);
}
