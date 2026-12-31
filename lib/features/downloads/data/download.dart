import 'package:flutter/foundation.dart';

import '../../../api/models/base_item_dto.dart';
import '../../../api/models/media_source_info.dart';

/// How far a download is, as kept on the device (the rest, [Activity], is
/// of the moment and starts over with the app).
enum DownloadStage {
  /// Wanted: waiting its turn or on its way.
  queued,

  /// The user stopped it; what came so far is kept.
  paused,

  /// It cannot go on by itself ([Download.problem]).
  failed,

  /// The whole file is here.
  done,
}

/// Why a download failed, as the user is told.
enum DownloadProblem {
  /// The device is full.
  noSpace,

  /// The server does not give this user the file.
  refused,

  /// The server no longer has it.
  gone,

  /// The file that came is not whole.
  incomplete,

  /// Anything else; the log says what.
  other,
}

/// What a [DownloadStage.queued] download is doing now.
enum Activity {
  /// Waiting for its turn, or for the network.
  waiting,

  /// Waiting for Wi-Fi (Settings: only over Wi-Fi).
  waitingForWifi,

  /// Coming.
  running,
}

/// Things downloaded together: a series, a season, an album, or a folder of
/// books (a manga's volumes).
typedef DownloadGroup = ({
  String id,
  String name,
  BaseItemKind type,

  /// A season's.
  String? seriesId,
});

/// [item] as a group of downloads; null for what is one file, or holds
/// something else.
DownloadGroup? groupOf(BaseItemDto item) => switch (item.type) {
  BaseItemKind.season when item.seriesId == null => null,
  BaseItemKind.series ||
  BaseItemKind.season ||
  BaseItemKind.musicAlbum ||
  BaseItemKind.folder => (
    id: item.id,
    name: item.name,
    type: item.type,
    seriesId: item.type == BaseItemKind.season ? item.seriesId : null,
  ),
  _ => null,
};

/// One item kept on the device: what the server said of it when it was
/// asked for, its file, and how far that is.
///
/// The server's answers are kept as they came ([itemJson], [parents],
/// [sourceJson]), not as the app reads them today: a later version of the
/// app finds the fields this one does not know. No token is among them
/// (see `withoutTokens`).
@immutable
class Download {
  Download({
    required this.itemJson,
    required this.fileName,
    required this.added,
    this.parents = const [],
    this.sourceJson,
    this.subtitles = const {},
    this.size,
    this.stage = DownloadStage.queued,
    this.problem,
    this.prepared = false,
    this.received = 0,
    this.activity = Activity.waiting,
  });

  /// Null when [json] is not one (another version's, a damaged file).
  static Download? fromJson(Object? json) {
    if (json case {
      'item': final Map<String, dynamic> item,
      'file': final String file,
      'added': final int added,
      'stage': final String stage,
    }) {
      try {
        final download = Download(
          itemJson: item,
          fileName: file,
          added: DateTime.fromMillisecondsSinceEpoch(added),
          parents: [
            if (json['parents'] case final List<dynamic> parents)
              for (final p in parents) p as Map<String, dynamic>,
          ],
          sourceJson: json['source'] as Map<String, dynamic>?,
          subtitles: {
            if (json['subtitles'] case final Map<String, dynamic> subtitles)
              for (final e in subtitles.entries)
                int.parse(e.key): e.value as String,
          },
          size: json['size'] as int?,
          stage: DownloadStage.values.byName(stage),
          problem: DownloadProblem.values.asNameMap()[json['problem']],
          prepared: json['prepared'] == true,
        );
        // Read now: what cannot be read is no download.
        download
          ..item
          ..source;
        return download;
      } on Object {
        return null;
      }
    }
    return null;
  }

  Map<String, Object?> toJson() => {
    'item': itemJson,
    'parents': parents,
    'source': ?sourceJson,
    'subtitles': {for (final e in subtitles.entries) '${e.key}': e.value},
    'file': fileName,
    'size': ?size,
    'stage': stage.name,
    'problem': ?problem?.name,
    'prepared': prepared,
    'added': added.millisecondsSinceEpoch,
  };

  final Map<String, dynamic> itemJson;

  /// What it belongs to: its series and season, its album, or the folder of
  /// its series of books.
  final List<Map<String, dynamic>> parents;

  /// The file's tracks and the ones to start with (a video's or a song's).
  final Map<String, dynamic>? sourceJson;

  /// Subtitles that are files of their own: stream index → file name.
  final Map<int, String> subtitles;

  /// The name of its file, in its own folder.
  final String fileName;

  /// The file's, in bytes; null until the server says.
  final int? size;
  final DateTime added;
  final DownloadStage stage;

  /// Set when [stage] is failed.
  final DownloadProblem? problem;

  /// Everything but the file is here (pictures, subtitles, thumbnails). Not
  /// yet: of [itemJson] and the file there is only what a list says.
  final bool prepared;

  /// Bytes of the file here so far.
  final int received;
  final Activity activity;

  late final BaseItemDto item = BaseItemDto.fromJson(itemJson);
  late final MediaSourceInfo? source = switch (sourceJson) {
    final Map<String, dynamic> json => MediaSourceInfo.fromJson(json),
    null => null,
  };

  String get id => item.id;
  bool get done => stage == DownloadStage.done;

  /// What it is shown with: its series, its album, its series of books.
  late final DownloadGroup? group = switch (item) {
    BaseItemDto(type: BaseItemKind.episode, seriesId: final String id) => (
      id: id,
      name: item.seriesName ?? item.name,
      type: BaseItemKind.series,
      seriesId: null,
    ),
    BaseItemDto(type: BaseItemKind.audio, albumId: final String id) => (
      id: id,
      name: item.album ?? item.name,
      type: BaseItemKind.musicAlbum,
      seriesId: null,
    ),
    BaseItemDto(type: BaseItemKind.book) =>
      parents
          .map(BaseItemDto.fromJson)
          .where((p) => p.type == BaseItemKind.folder)
          .map(groupOf)
          .firstOrNull,
    _ => null,
  };

  /// Whether it is [id], or part of it (a series, a season, an album, a
  /// folder of books).
  bool isOf(String id) =>
      item.id == id ||
      item.seriesId == id ||
      item.seasonId == id ||
      item.albumId == id ||
      group?.id == id;

  /// From 0 to 1; null while the size is not known.
  double? get progress => switch (size) {
    final int size when size > 0 => (received / size).clamp(0.0, 1.0),
    _ => null,
  };

  /// This download, with what the server says of it in full.
  Download describedAs(Download full) => Download(
    itemJson: full.itemJson,
    fileName: full.fileName,
    added: added,
    parents: full.parents,
    sourceJson: full.sourceJson,
    size: full.size ?? size,
    stage: stage,
    received: received,
    activity: activity,
  );

  Download copyWith({
    DateTime? added,
    List<Map<String, dynamic>>? parents,
    Map<String, dynamic>? sourceJson,
    Map<int, String>? subtitles,
    int? size,
    DownloadStage? stage,
    DownloadProblem? problem,
    bool? prepared,
    int? received,
    Activity? activity,
  }) {
    final next = stage ?? this.stage;
    return Download(
      itemJson: itemJson,
      fileName: fileName,
      added: added ?? this.added,
      parents: parents ?? this.parents,
      sourceJson: sourceJson ?? this.sourceJson,
      subtitles: subtitles ?? this.subtitles,
      size: size ?? this.size,
      stage: next,
      // Only a failed one has a problem.
      problem: next == DownloadStage.failed ? problem ?? this.problem : null,
      prepared: prepared ?? this.prepared,
      received: received ?? this.received,
      activity: activity ?? this.activity,
    );
  }
}

/// The server's [source] without what must not be written to disk: the
/// addresses in it carry the access token.
Map<String, dynamic> withoutTokens(Map<String, dynamic> source) => {
  for (final MapEntry(:key, :value) in source.entries)
    if (key != 'TranscodingUrl')
      key: key == 'MediaStreams' && value is List
          ? [
              for (final stream in value)
                if (stream is Map<String, dynamic>)
                  {
                    for (final e in stream.entries)
                      if (e.key != 'DeliveryUrl') e.key: e.value,
                  },
            ]
          : value,
};

/// The ending of an item's file, for its name here: from its [path] on the
/// server, else its [container]. Only letters and digits get through: both
/// are the server's words, and end up in a path.
String fileEnding({String? path, String? container}) {
  final dot = path?.lastIndexOf('.') ?? -1;
  for (final ending in [
    if (dot >= 0) path!.substring(dot + 1),
    ?container?.split(',').first,
  ]) {
    if (RegExp(r'^[A-Za-z0-9]{1,8}$').hasMatch(ending)) {
      return ending.toLowerCase();
    }
  }
  return 'bin';
}
