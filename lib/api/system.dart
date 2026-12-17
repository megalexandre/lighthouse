import 'jellyfin_api.dart';
import 'models/public_system_info.dart';

const _publicSystemInfo = '/System/Info/Public';

extension SystemApi on JellyfinApi {
  /// Works without a login.
  Future<PublicSystemInfo> publicSystemInfo() =>
      getJson(_publicSystemInfo, PublicSystemInfo.fromJson);

  /// [publicSystemInfo], and the base URL of the server that answered it:
  /// [JellyfinApi.baseUrl], unless the server redirected the call (a proxy
  /// sending http to https, most often). dio follows a redirect for a GET
  /// but never for a POST, so the login, sent to the old address, would
  /// fail with the redirect's status: the address to keep is the new one.
  Future<({PublicSystemInfo info, String baseUrl})>
  locatePublicSystemInfo() async {
    final (info, url) = await getJsonFrom(
      _publicSystemInfo,
      PublicSystemInfo.fromJson,
    );
    return (info: info, baseUrl: serverBaseUrl(url) ?? baseUrl);
  }
}

/// The server's base URL, no trailing slash, from [url] of its
/// `/System/Info/Public`; null when [url] is something else (a redirect to
/// a login page of a proxy, say).
String? serverBaseUrl(Uri url) {
  if (!url.path.endsWith(_publicSystemInfo)) return null;
  final path = url.path.substring(
    0,
    url.path.length - _publicSystemInfo.length,
  );
  return Uri(
    scheme: url.scheme,
    host: url.host,
    port: url.port,
    path: path.endsWith('/') ? path.substring(0, path.length - 1) : path,
  ).toString();
}
