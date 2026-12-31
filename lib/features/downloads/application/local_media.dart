import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../api/models/base_item_dto.dart';
import '../../../api/models/media_stream.dart';
import '../../../api/models/playback_report.dart';
import '../../../core/failure.dart';
import '../../library/data/library_repository.dart';
import '../../offline/application/offline_providers.dart';
import '../../player/data/playback_plan.dart';
import '../../reader/data/book_source.dart';
import '../data/download.dart';
import '../data/download_source.dart';
import 'downloads_controller.dart';
import 'downloads_providers.dart';

/// What was downloaded, for the player and the reader: they ask here before
/// the server, connected or not. Null: not on this device.
final localMediaProvider = Provider<LocalMedia>(LocalMedia.new);

class LocalMedia {
  LocalMedia(this._ref);

  final Ref _ref;

  Future<Download?> _done(String itemId) async {
    final download = (await _ref.read(downloadsProvider.future))[itemId];
    return download != null && download.done ? download : null;
  }

  Future<bool> has(String itemId) async => await _done(itemId) != null;

  /// How long the server may take to describe what is here anyway.
  static const patience = Duration(seconds: 4);

  /// The item [itemId] to play or read. The server's word for it, unless it
  /// was downloaded and the server is away (or as good as).
  Future<BaseItemDto> item(String itemId) async {
    final library = _ref.read(libraryRepositoryProvider);
    if (!await has(itemId)) return library.item(itemId);
    try {
      return await library.item(itemId).timeout(patience);
    } on ServerUnreachable {
      return _ref.read(offlineLibraryProvider).item(itemId);
    } on TimeoutException {
      return _ref.read(offlineLibraryProvider).item(itemId);
    }
  }

  /// How to play the file of [item] with the given tracks (server indexes;
  /// subtitle -1 = none), or the user's defaults when it was downloaded.
  Future<PlaybackPlan?> plan(
    BaseItemDto item, {
    Duration start = Duration.zero,
    int? audioStreamIndex,
    int? subtitleStreamIndex,
  }) async {
    final itemId = item.id;
    final download = await _done(itemId);
    final source = download?.source;
    final store = _ref.read(downloadStoreProvider);
    if (download == null || source == null || store == null) return null;
    final streams = <MediaStream>[];
    for (final stream in source.mediaStreams) {
      if (!stream.isExternal) {
        // In the file, whatever the server would have done with it.
        streams.add(
          stream.copyWith(
            deliveryMethod: stream.type == MediaStreamType.subtitle
                ? SubtitleDeliveryMethod.embed
                : null,
            deliveryUrl: null,
          ),
        );
      } else if (download.subtitles[stream.index] case final String name) {
        streams.add(
          stream.copyWith(
            deliveryMethod: SubtitleDeliveryMethod.external,
            deliveryUrl: '${await store.locate(itemId, name)}',
          ),
        );
      }
    }
    int? known(int? index, MediaStreamType type) =>
        streams.any((s) => s.index == index && s.type == type) ? index : null;
    return PlaybackPlan(
      item: item,
      source: source.copyWith(mediaStreams: streams),
      playSessionId: null,
      method: PlayMethod.directPlay,
      url: await store.locate(itemId, download.fileName),
      headers: const {},
      start: start,
      audioStreamIndex: known(
        audioStreamIndex ?? source.defaultAudioStreamIndex,
        MediaStreamType.audio,
      ),
      // -1, "none", is no stream's.
      subtitleStreamIndex: known(
        subtitleStreamIndex ?? source.defaultSubtitleStreamIndex,
        MediaStreamType.subtitle,
      ),
    );
  }

  /// A sheet of seek-bar thumbnails.
  Future<Uint8List?> thumbnails(String itemId, int width, int tile) async {
    if (await _done(itemId) == null) return null;
    return _ref
        .read(downloadStoreProvider)
        ?.readExtra(itemId, thumbnailsName(width, tile));
  }

  Future<BookSource?> book(String itemId) async {
    final download = await _done(itemId);
    final store = _ref.read(downloadStoreProvider);
    if (download == null || store == null) return null;
    return BookFile(
      (await store.locate(itemId, download.fileName)).toFilePath(),
    );
  }
}
