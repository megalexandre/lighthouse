import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'jellyfin_api.dart';
import 'models/playback_info_dto.dart';
import 'models/playback_info_response.dart';
import 'models/playback_report.dart';
import 'models/user_item_data_dto.dart';

extension PlaybackApi on JellyfinApi {
  /// How this client can play [itemId]: media sources, each with direct
  /// play / transcode decided by the server from [request]'s profile.
  Future<PlaybackInfoResponse> playbackInfo(
    String itemId,
    PlaybackInfoDto request,
  ) => postJson(
    '/Items/$itemId/PlaybackInfo',
    PlaybackInfoResponse.fromJson,
    body: request.toJson(),
    query: {'userId': request.userId},
    // Only reads: asking twice is harmless.
    retryable: true,
  );

  /// Downloads [size] random bytes, to time the network. [onReceived] hears
  /// how many came so far; [cancel] cuts it short, which is no failure.
  Future<void> bitrateTest(
    int size, {
    required void Function(int bytes) onReceived,
    required CancelToken cancel,
  }) => guard((dio) async {
    try {
      await dio.get<List<int>>(
        '/Playback/BitrateTest',
        queryParameters: {'size': size},
        options: Options(responseType: ResponseType.bytes),
        onReceiveProgress: (bytes, _) => onReceived(bytes),
        cancelToken: cancel,
      );
    } on DioException catch (e) {
      if (e.type != DioExceptionType.cancel) rethrow;
    }
  });

  Future<void> reportPlaybackStart(PlaybackProgressInfo info) =>
      post('/Sessions/Playing', body: info.toJson());

  Future<void> reportPlaybackProgress(PlaybackProgressInfo info) =>
      // The latest position again: harmless twice.
      post('/Sessions/Playing/Progress', body: info.toJson(), retryable: true);

  Future<void> reportPlaybackStopped(PlaybackStopInfo info) =>
      post('/Sessions/Playing/Stopped', body: info.toJson());

  Future<UserItemDataDto> markPlayed(String userId, String itemId) => postJson(
    '/UserPlayedItems/$itemId',
    UserItemDataDto.fromJson,
    query: {'userId': userId},
  );

  Future<UserItemDataDto> markUnplayed(String userId, String itemId) =>
      deleteJson(
        '/UserPlayedItems/$itemId',
        UserItemDataDto.fromJson,
        query: {'userId': userId},
      );
}

/// URL of the file itself, for direct play. [audio] picks the audio
/// endpoint (music); both serve the file untouched with `static=true`.
/// [apiKey]: the access token in the URL, only for a player that cannot
/// send it as a header (a browser's `<video>`); the URL is then a secret.
Uri staticStreamUrl(
  String baseUrl,
  String itemId, {
  required String mediaSourceId,
  String? playSessionId,
  bool audio = false,
  String? apiKey,
}) {
  final base = Uri.parse(baseUrl);
  return base.replace(
    path: '${base.path}/${audio ? 'Audio' : 'Videos'}/$itemId/stream',
    queryParameters: {
      'static': 'true',
      'mediaSourceId': mediaSourceId,
      'playSessionId': ?playSessionId,
      'api_key': ?apiKey,
    },
  );
}

/// A server-relative URL from the API (TranscodingUrl, DeliveryUrl) made
/// absolute.
Uri serverUrl(String baseUrl, String relative) {
  final base = Uri.parse(baseUrl);
  final rel = Uri.parse(relative);
  return base.replace(
    path: '${base.path}${rel.path}',
    query: rel.hasQuery ? rel.query : null,
  );
}

extension TrickplayApi on JellyfinApi {
  /// Tile [index] of an item's seek-bar thumbnails at [width] (an encoded
  /// JPEG). Fetched with the session's credentials: the server wants them,
  /// and a token never goes in a URL.
  Future<Uint8List> trickplayTile(
    String itemId, {
    required String mediaSourceId,
    required int width,
    required int index,
  }) => guard((dio) async {
    final res = await dio.get<List<int>>(
      '/Videos/$itemId/Trickplay/$width/$index.jpg',
      queryParameters: {'mediaSourceId': mediaSourceId},
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(res.data!);
  });
}
