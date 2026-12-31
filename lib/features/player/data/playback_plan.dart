import 'package:flutter/foundation.dart';

import '../../../api/models/base_item_dto.dart';
import '../../../api/models/media_source_info.dart';
import '../../../api/models/media_stream.dart';
import '../../../api/models/playback_info_response.dart';
import '../../../api/models/playback_report.dart';
import '../../../api/playback.dart';
import '../../../core/failure.dart';
import '../../streaming/domain/bitrate.dart';

/// Everything needed to start playing one item: which source, how, from
/// which URL, and the tracks to start with.
@immutable
class PlaybackPlan {
  const PlaybackPlan({
    required this.item,
    required this.source,
    required this.playSessionId,
    required this.method,
    required this.url,
    required this.headers,
    required this.start,
    this.audioStreamIndex,
    this.subtitleStreamIndex,
    this.embeddedTracks = true,
    this.limit,
  });

  final BaseItemDto item;
  final MediaSourceInfo source;
  final String? playSessionId;
  final PlayMethod method;

  /// Carries an access token in its query when transcoding: never log it.
  final Uri url;

  /// HTTP headers for the stream (the Authorization header).
  final Map<String, String> headers;
  final Duration start;

  /// Server stream indexes ([MediaStream.index]) to start with; null
  /// subtitle means none.
  final int? audioStreamIndex;
  final int? subtitleStreamIndex;

  /// The most the server was asked to send; null: no limit.
  final Bitrate? limit;

  /// Whether it plays a file on this device (a download).
  bool get local => url.isScheme('file');

  /// Whether the server makes the stream itself, as it is played.
  bool get converted => method == PlayMethod.transcode;

  /// The bitrate of what is streamed: the file's, or what a file over the
  /// [limit] is converted down to. Null when not known: the server did not
  /// say, or converts for another reason (what the player cannot play), to
  /// a bitrate of its own.
  Bitrate? get bitrate {
    final file = switch (source.bitrate) {
      final int bits => Bitrate(bits),
      null => null,
    };
    if (!converted) return file;
    final limit = this.limit;
    if (file == null || limit == null) return null;
    return file.bitsPerSecond > limit.bitsPerSecond ? limit : null;
  }

  /// The best guess of [bitrate], to compare with what the network carries:
  /// the file's when nothing better is known.
  Bitrate? get roughBitrate => bitrate ?? _most(limit);

  /// Whether the server would send another stream if asked for [limit].
  bool changesWithin(Bitrate? limit) => _most(limit) != _most(this.limit);

  Bitrate? _most(Bitrate? limit) => switch (source.bitrate) {
    final int file when limit == null || file <= limit.bitsPerSecond => Bitrate(
      file,
    ),
    _ => limit,
  };

  /// Whether the player can pick one of the file's own tracks (mpv). A
  /// browser plays the file's default audio and no subtitle in it: another
  /// track needs a new stream from the server ([RestartStream]).
  final bool embeddedTracks;

  /// The audio a browser plays from this stream by itself: in a transcode,
  /// the one asked for; else the file's default track, or its first.
  int? get playedAudioStreamIndex {
    if (method == PlayMethod.transcode) return audioStreamIndex;
    final audio = audioStreamIndexes;
    final defaults = [
      for (final s in audioStreams)
        if (s.isDefault && !s.isExternal) s.index,
    ];
    return defaults.isNotEmpty ? defaults.first : audio.firstOrNull;
  }

  List<int> get audioStreamIndexes => [
    for (final s in audioStreams)
      if (!s.isExternal) s.index,
  ];

  List<MediaStream> get audioStreams => [
    for (final s in source.mediaStreams)
      if (s.type == MediaStreamType.audio) s,
  ];

  List<MediaStream> get subtitleStreams => [
    for (final s in source.mediaStreams)
      if (s.type == MediaStreamType.subtitle) s,
  ];
}

/// Picks how to play [item] from the server's [response]: direct play
/// when the server allows it (the usual case, mpv plays nearly anything),
/// else the server's transcode. Throws [NotPlayable] when neither works.
/// [subtitleStreamIndex] -1 asks for no subtitle. [urlToken]: the access
/// token goes in the stream's URL too, for a player that cannot send
/// headers (a browser's `<video>`); see [PlaybackPlan.embeddedTracks].
/// [limit]: what the server was asked for.
PlaybackPlan planPlayback(
  BaseItemDto item,
  PlaybackInfoResponse response, {
  required String baseUrl,
  required String authorization,
  Duration start = Duration.zero,
  int? audioStreamIndex,
  int? subtitleStreamIndex,
  bool embeddedTracks = true,
  String? urlToken,
  Bitrate? limit,
}) {
  if (response.errorCode case final String code) throw NotPlayable(code);
  if (response.mediaSources.isEmpty) throw const NotPlayable('no source');
  final source = response.mediaSources.first;

  final (PlayMethod method, Uri url) = switch (source) {
    MediaSourceInfo(supportsDirectPlay: true) => (
      PlayMethod.directPlay,
      _static(item, source, response, baseUrl, urlToken),
    ),
    MediaSourceInfo(supportsDirectStream: true) => (
      PlayMethod.directStream,
      _static(item, source, response, baseUrl, urlToken),
    ),
    MediaSourceInfo(transcodingUrl: final String transcode) => (
      PlayMethod.transcode,
      serverUrl(baseUrl, transcode),
    ),
    _ => throw const NotPlayable('no compatible stream'),
  };

  // Asked for, else the server's default (which follows the user's
  // language preferences).
  final subtitle = subtitleStreamIndex ?? source.defaultSubtitleStreamIndex;
  return PlaybackPlan(
    item: item,
    source: source,
    playSessionId: response.playSessionId,
    method: method,
    url: url,
    headers: {'Authorization': authorization},
    start: start,
    audioStreamIndex: audioStreamIndex ?? source.defaultAudioStreamIndex,
    // -1 is the server's "none".
    subtitleStreamIndex: subtitle == null || subtitle < 0 ? null : subtitle,
    embeddedTracks: embeddedTracks,
    limit: limit,
  );
}

Uri _static(
  BaseItemDto item,
  MediaSourceInfo source,
  PlaybackInfoResponse response,
  String baseUrl,
  String? token,
) => staticStreamUrl(
  baseUrl,
  item.id,
  mediaSourceId: source.id,
  playSessionId: response.playSessionId,
  audio: item.type == BaseItemKind.audio,
  apiKey: token,
);
