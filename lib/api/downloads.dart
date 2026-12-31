import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'jellyfin_api.dart';
import 'models/playback_info_dto.dart';
import 'retry_interceptor.dart';

/// What a download keeps with its file: the server's answers as they came,
/// so a later version of the app can read what this one does not.
extension DownloadsApi on JellyfinApi {
  /// `ItemsApi.item`, unread.
  Future<Map<String, dynamic>> itemJson(String userId, String itemId) =>
      getJson('/Items/$itemId', (json) => json, query: {'userId': userId});

  /// `PlaybackApi.playbackInfo`, unread. It may hold the access token.
  Future<Map<String, dynamic>> playbackInfoJson(
    String itemId,
    PlaybackInfoDto request,
  ) => guard((dio) async {
    final res = await dio.post<Map<String, dynamic>>(
      '/Items/$itemId/PlaybackInfo',
      data: request.toJson(),
      queryParameters: {'userId': request.userId},
      options: Options(extra: RetryInterceptor.retryable),
    );
    return res.data!;
  });

  /// A small file of the server's (a picture, a subtitle).
  Future<Uint8List> fileBytes(Uri url) => guard((dio) async {
    final res = await dio.getUri<List<int>>(
      url,
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(res.data!);
  });
}

/// Where the server gives an item's own file, to who may have it.
Uri itemFileUrl(String baseUrl, String itemId) {
  final base = Uri.parse(baseUrl);
  return base.replace(path: '${base.path}/Items/$itemId/Download');
}
