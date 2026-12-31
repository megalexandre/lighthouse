import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../api/client_info.dart';
import '../../../api/downloads.dart';
import '../../../api/images.dart';
import '../../../api/items.dart';
import '../../../api/models/base_item_dto.dart';
import '../../../api/models/media_source_info.dart';
import '../../../api/models/media_stream.dart';
import '../../../api/models/playback_info_dto.dart';
import '../../../api/playback.dart';
import '../../../api/users.dart';
import '../../auth/data/session.dart';
import '../../auth/data/session_client.dart';
import '../../player/application/trickplay.dart';
import '../../player/data/device_profile.dart';
import 'download.dart';
import 'download_engine.dart';
import 'download_store.dart';

/// Something small kept beside a download: its [name] there, and how to get
/// it.
typedef DownloadExtra = ({
  String name,
  Future<Uint8List> Function() fetch,

  /// The stream it is the file of, for a subtitle.
  int? subtitle,
});

/// What downloads ask the server. Every method throws a `Failure`.
abstract interface class DownloadSource {
  /// Whether the server lets the user download at all.
  Future<bool> allowed();

  /// All the server says of the item, to keep with its file.
  Future<Download> describe(String itemId);

  /// The files of [group] the user may have, in order, each as far as a list
  /// tells: enough to say how much they take and to ask for them. The rest
  /// comes with [describe].
  Future<List<Download>> filesIn(DownloadGroup group);

  /// What goes beside the file: pictures, subtitles, thumbnails.
  List<DownloadExtra> extras(Download download);

  /// Where the file is now, and the headers that get it.
  Future<DownloadRequest> request(Download download, Uri target);
}

class JellyfinDownloadSource implements DownloadSource {
  JellyfinDownloadSource(
    Session session,
    this._clientInfo, {
    required void Function() onUnauthorized,
    ReachabilityListener? onReachability,
    HttpClientAdapter? adapter,
  }) : _client = SessionClient(
         session,
         _clientInfo,
         onUnauthorized: onUnauthorized,
         onReachability: onReachability,
         adapter: adapter,
       );

  final Future<ClientInfo> Function() _clientInfo;
  final SessionClient _client;

  /// The subtitles' addresses of a download being prepared, by item: they
  /// carry the token, so they stay out of the [Download].
  final _subtitles = <String, Map<int, Uri>>{};

  @override
  Future<bool> allowed() => _client.call(
    (api) async => (await api.me()).policy?.enableContentDownloading ?? true,
  );

  @override
  Future<Download> describe(String itemId) => _client.call((api) async {
    final json = await api.itemJson(_client.userId, itemId);
    final item = BaseItemDto.fromJson(json);
    // A book's series is the folder it sits in, if not the library itself
    // (see LibraryRepository.nextInSeries).
    final folder = item.type == BaseItemKind.book
        ? (await api.ancestors(_client.userId, itemId)).firstOrNull
        : null;
    final parents = await Future.wait([
      for (final id in [
        item.seriesId,
        item.seasonId,
        item.albumId,
        if (folder?.type == BaseItemKind.folder) folder!.id,
      ])
        if (id != null) api.itemJson(_client.userId, id),
    ]);
    final file = _fileOf(item);
    Map<String, dynamic>? source;
    if (file != null) {
      final info = await api.playbackInfoJson(
        itemId,
        PlaybackInfoDto(
          userId: _client.userId,
          deviceProfile: appDeviceProfile(),
          mediaSourceId: file.id,
        ),
      );
      if (info['MediaSources'] case [final Map<String, dynamic> first, ...]) {
        _subtitles[itemId] = {
          for (final s in MediaSourceInfo.fromJson(first).mediaStreams)
            if (s case MediaStream(
              type: MediaStreamType.subtitle,
              isExternal: true,
              :final index,
              :final String deliveryUrl,
            ))
              index: serverUrl(_client.baseUrl, deliveryUrl),
        };
        source = withoutTokens(first);
      }
    }
    return Download(
      itemJson: json,
      parents: parents,
      sourceJson: source,
      fileName:
          'media.${fileEnding(path: json['Path'] as String?, container: file?.container)}',
      size: file?.size,
      added: DateTime.now(),
    );
  });

  @override
  Future<List<Download>> filesIn(DownloadGroup group) =>
      _client.call((api) async {
        final user = _client.userId;
        final files = switch (group.type) {
          BaseItemKind.series => await api.episodeFilesJson(user, group.id),
          BaseItemKind.season => await api.episodeFilesJson(
            user,
            group.seriesId!,
            seasonId: group.id,
          ),
          BaseItemKind.musicAlbum => await api.filesInJson(
            user,
            group.id,
            kind: BaseItemKind.audio,
            sortBy: const [ItemSort.parentIndex, ItemSort.index, ItemSort.name],
          ),
          _ => await api.filesInJson(
            user,
            group.id,
            kind: BaseItemKind.book,
            sortBy: const [ItemSort.name],
          ),
        };
        // A book does not name its folder: the others name what they are of.
        final parents = group.type == BaseItemKind.folder
            ? [await api.itemJson(user, group.id)]
            : const <Map<String, dynamic>>[];
        final now = DateTime.now();
        return [
          for (final json in files)
            if (BaseItemDto.fromJson(json) case final item
                when item.canDownload ?? false)
              Download(
                itemJson: json,
                parents: parents,
                fileName: 'media.bin',
                size: _fileOf(item)?.size,
                added: now,
              ),
        ];
      });

  /// The item's own file is what the server gives (12.4, GetDownload);
  /// others are other versions of it.
  static MediaSourceInfo? _fileOf(BaseItemDto item) =>
      item.mediaSources.where((s) => s.id == item.id).firstOrNull ??
      item.mediaSources.firstOrNull;

  @override
  List<DownloadExtra> extras(Download download) {
    final item = download.item;
    final owners = [
      item,
      for (final parent in download.parents) BaseItemDto.fromJson(parent),
    ];
    Future<Uint8List> get(Uri url) => _client.call((api) => api.fileBytes(url));
    DownloadExtra image(BaseItemDto of, ImageType type, String tag, int width) {
      final url = itemImageUrl(
        _client.baseUrl,
        of.id,
        type,
        tag: tag,
        maxWidth: width,
      );
      return (
        name: pictureName(of.id, type),
        fetch: () => get(url),
        subtitle: null,
      );
    }

    return [
      for (final of in owners) ...[
        if (of.primaryImageTag case final String tag)
          image(of, ImageType.primary, tag, 800),
        if (of.imageTags['Logo'] case final String tag)
          image(of, ImageType.logo, tag, 800),
        if (of.backdropImageTags.firstOrNull case final String tag)
          image(of, ImageType.backdrop, tag, 1920),
      ],
      for (final MapEntry(key: index, value: url)
          in (_subtitles.remove(item.id) ?? const <int, Uri>{}).entries)
        (
          // Its format is the address's ending ("Stream.subrip").
          name: 'subtitle-$index.${fileEnding(path: url.path)}',
          fetch: () => get(url),
          subtitle: index,
        ),
      if (download.source case final MediaSourceInfo source)
        if (trickplayOf(item, source.id) case (:final sourceId, :final info))
          for (var tile = 0; tile < info.tileCount; tile++)
            (
              name: thumbnailsName(info.width, tile),
              fetch: () => _client.call(
                (api) => api.trickplayTile(
                  item.id,
                  mediaSourceId: sourceId,
                  width: info.width,
                  index: tile,
                ),
              ),
              subtitle: null,
            ),
    ];
  }

  @override
  Future<DownloadRequest> request(Download download, Uri target) async {
    final session = _client.session;
    return DownloadRequest(
      id: download.id,
      title: download.item.name,
      url: itemFileUrl(session.server.url, download.id),
      headers: {
        'Authorization': (await _clientInfo()).authorizationHeader(
          token: session.token,
        ),
      },
      target: target,
    );
  }
}

/// The name a picture of [itemId] is kept under, beside a download.
String pictureName(String itemId, ImageType type) =>
    '${type.name}-${downloadKey([itemId])}.img';

/// The name of a sheet of seek-bar thumbnails.
String thumbnailsName(int width, int tile) => 'thumbnails-$width-$tile.jpg';
