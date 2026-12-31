import 'dart:async';
import 'dart:typed_data';

import 'package:lighthouse/api/models/base_item_dto.dart';
import 'package:lighthouse/core/failure.dart';
import 'package:lighthouse/features/downloads/data/download.dart';
import 'package:lighthouse/features/downloads/data/download_engine.dart';
import 'package:lighthouse/features/downloads/data/download_source.dart';
import 'package:lighthouse/features/downloads/data/download_store.dart';

/// Downloads kept in memory: it outlives the app, as a disk does.
class MemoryDownloadStore implements DownloadStore {
  /// What was saved, read back through JSON as from a disk.
  final saved = <String, Map<String, Object?>>{};

  /// `itemId/name` → its bytes, or only its size for a file.
  final files = <String, int>{};
  final extras = <String, Uint8List>{};
  int? free = 100 * 1000 * 1000 * 1000;

  /// Refuses to save: the disk is full.
  bool full = false;

  void _check() {
    if (full) throw const StorageFailure('full', target: StorageTarget.disk);
  }

  @override
  Future<List<Download>> load() async => [
    for (final json in saved.values) Download.fromJson(json)!,
  ];

  @override
  Future<void> save(Download download) async {
    _check();
    saved[download.id] = download.toJson();
  }

  @override
  Future<void> remove(String id) async {
    saved.remove(id);
    files.removeWhere((path, _) => path.startsWith('$id/'));
    extras.removeWhere((path, _) => path.startsWith('$id/'));
  }

  @override
  Future<void> writeExtra(String id, String name, Uint8List bytes) async {
    _check();
    extras['$id/$name'] = bytes;
  }

  @override
  Future<Uint8List?> readExtra(String id, String name) async =>
      extras['$id/$name'];

  @override
  Future<Uri> locate(String id, String name) async =>
      Uri.file('/downloads/$id/$name');

  @override
  Future<int?> sizeOf(String id, String name) async => files['$id/$name'];

  @override
  Future<void> removeFile(String id, String name) async =>
      files.remove('$id/$name');

  @override
  Future<int?> freeSpace() async => free;
}

/// An engine the test drives: nothing comes until it says so.
class FakeDownloadEngine implements DownloadEngine {
  FakeDownloadEngine(this.store);

  final MemoryDownloadStore store;
  final _events = StreamController<DownloadEvent>.broadcast();

  /// Under way, by id.
  final requests = <String, DownloadRequest>{};

  /// Everything asked of it, in order: 'download x', 'pause x'...
  final calls = <String>[];
  bool? wifiOnly;
  int starts = 0;
  bool askedToNotify = false;

  void say(DownloadEvent event) => _events.add(event);

  /// The whole file of [id] comes, of [size] bytes.
  void finish(String id, int size) {
    store.files['$id/${requests[id]!.target.pathSegments.last}'] = size;
    requests.remove(id);
    say(DownloadFinished(id));
  }

  @override
  Stream<DownloadEvent> get events => _events.stream;

  @override
  Future<void> start() async => starts++;

  @override
  Future<Set<String>> active() async => requests.keys.toSet();

  @override
  Future<void> download(DownloadRequest request) async {
    calls.add('download ${request.id}');
    requests[request.id] = request;
    say(DownloadWaiting(request.id));
  }

  @override
  Future<void> pause(String id) async {
    calls.add('pause $id');
    requests.remove(id);
  }

  @override
  Future<void> cancel(String id) async {
    calls.add('cancel $id');
    requests.remove(id);
  }

  @override
  Future<void> cancelAll() async {
    calls.add('cancelAll');
    requests.clear();
  }

  @override
  Future<void> setWifiOnly({required bool wifiOnly}) async =>
      this.wifiOnly = wifiOnly;

  @override
  Future<void> askToNotify() async => askedToNotify = true;
}

/// The server's side: any item can be had, [sizes] says how big.
class FakeDownloadSource implements DownloadSource {
  bool allows = true;
  Failure? failure;

  /// Item id → what the server says of it (else a plain movie).
  final items = <String, Map<String, dynamic>>{};
  final sizes = <String, int>{};

  /// Folder id → the books in it: a book does not name its folder.
  final folders = <String, ({String name, List<String> books})>{};

  /// The items described, in order; [asked] counts the tries, too.
  final described = <String>[];
  int asked = 0;

  /// Thrown for one item, by id.
  final refused = <String, Failure>{};

  /// What goes beside every file.
  List<DownloadExtra> extraFiles = [];

  static Map<String, dynamic> itemJson(
    String id, {
    String name = 'Movie',
    String type = 'Movie',
  }) => {'Id': id, 'Name': name, 'Type': type, 'CanDownload': true};

  @override
  Future<bool> allowed() async => allows;

  @override
  Future<List<Download>> filesIn(DownloadGroup group) async {
    if (failure case final Failure f) throw f;
    return [
      for (final json in items.values)
        if (json['CanDownload'] == true &&
            ([
                  json['SeriesId'],
                  json['SeasonId'],
                  json['AlbumId'],
                ].contains(group.id) ||
                (folders[group.id]?.books.contains(json['Id']) ?? false)))
          Download(
            itemJson: json,
            parents: _parentsOf(json['Id'] as String),
            fileName: 'media.bin',
            size: sizes[json['Id']],
            added: DateTime(2026, 12, 31),
          ),
    ];
  }

  List<Map<String, dynamic>> _parentsOf(String id) => [
    for (final MapEntry(key: folder, :value) in folders.entries)
      if (value.books.contains(id))
        {'Id': folder, 'Name': value.name, 'Type': 'Folder'},
  ];

  @override
  Future<Download> describe(String itemId) async {
    asked++;
    if (failure ?? refused[itemId] case final Failure f) throw f;
    described.add(itemId);
    final json = items[itemId] ?? itemJson(itemId);
    final book = BaseItemDto.fromJson(json).type == BaseItemKind.book;
    return Download(
      itemJson: json,
      parents: _parentsOf(itemId),
      fileName: book ? 'media.pdf' : 'media.mkv',
      size: sizes[itemId],
      sourceJson: book
          ? null
          : {
              'Id': itemId,
              'Container': 'mkv',
              'DefaultAudioStreamIndex': 1,
              'MediaStreams': [
                {'Index': 0, 'Type': 'Video'},
                {'Index': 1, 'Type': 'Audio', 'Language': 'eng'},
                {'Index': 2, 'Type': 'Subtitle', 'Language': 'eng'},
                {
                  'Index': 3,
                  'Type': 'Subtitle',
                  'Language': 'por',
                  'IsExternal': true,
                },
              ],
            },
      added: DateTime(2026, 12, 31),
    );
  }

  @override
  List<DownloadExtra> extras(Download download) => extraFiles;

  @override
  Future<DownloadRequest> request(Download download, Uri target) async =>
      DownloadRequest(
        id: download.id,
        title: download.item.name,
        url: Uri.parse('http://jellyfin.test:8096/Items/${download.id}'),
        headers: const {'Authorization': 'MediaBrowser Token="token-1"'},
        target: target,
      );
}
