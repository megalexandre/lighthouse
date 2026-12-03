import 'package:dio/dio.dart';

import '../core/failure.dart';
import 'jellyfin_api.dart';

/// A book's annotations as the server keeps them, and the version they
/// are at ([etag]; `"0"` when it has none yet).
typedef RemoteAnnotations = ({Map<String, dynamic> data, String etag});

/// The Lighthouse plugin's endpoints (plugin/AnnotationsController.cs): a
/// server without the plugin answers 404.
extension AnnotationsApi on JellyfinApi {
  static String _path(String itemId) =>
      '/Lighthouse/Api/Books/$itemId/Annotations';

  /// The signed-in user's annotations in the book.
  Future<RemoteAnnotations> annotations(String itemId) => guard((dio) async {
    final res = await dio.get<Object>(_path(itemId));
    final data = res.data;
    final etag = res.headers.value('etag');
    if (data is! Map<String, dynamic> || etag == null) {
      throw const ServerError('annotations: no JSON object or no ETag');
    }
    return (data: data, etag: etag);
  });

  /// Replaces them, if they are still at [etag]: the new version's ETag,
  /// or null when another device saved first (412: read, merge, retry).
  Future<String?> putAnnotations(
    String itemId,
    Map<String, dynamic> data, {
    required String etag,
  }) => guard((dio) async {
    final res = await dio.put<void>(
      _path(itemId),
      data: data,
      options: Options(
        headers: {'If-Match': etag},
        validateStatus: (s) => s != null && (s < 300 || s == 412),
      ),
    );
    if (res.statusCode == 412) return null;
    return res.headers.value('etag') ??
        (throw const ServerError('annotations: no ETag after a write'));
  });
}
