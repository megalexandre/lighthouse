import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../api/client_info.dart';
import '../../../api/http_adapter.dart';
import '../../../core/input_kind.dart';
import '../../../core/platform.dart';
import '../../auth/application/auth_controller.dart';
import '../../server/application/connection_controller.dart';
import '../../settings/data/settings_repository.dart';
import '../data/download_engine.dart';
import '../data/download_source.dart';
import '../data/download_store.dart';
import '../data/platform_engine_io.dart'
    if (dart.library.js_interop) '../data/platform_engine_web.dart';

/// Whether this platform keeps downloads in the app. A browser does not yet
/// (O4 in docs/PLAN.md).
final downloadsSupportedProvider = Provider<bool>((_) => !onWeb);

/// Whether "only over Wi-Fi" means something here: a phone or a tablet. A
/// TV is often on a cable, which that rule would shut out; a computer has no
/// mobile data.
final wifiRuleProvider = Provider<bool>(
  (ref) => onAndroid && !ref.watch(televisionProvider),
);

/// The user's choice in Settings (this device's).
final wifiOnlyProvider = AsyncNotifierProvider<WifiOnlyController, bool>(
  WifiOnlyController.new,
);

class WifiOnlyController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() =>
      ref.watch(settingsRepositoryProvider).downloadsWifiOnly();

  Future<void> set({required bool wifiOnly}) async {
    await ref
        .read(settingsRepositoryProvider)
        .setDownloadsWifiOnly(wifiOnly: wifiOnly);
    if (ref.mounted) state = AsyncData(wifiOnly);
  }
}

/// The folder of every user's downloads: in the app's data, not in its cache,
/// which the system empties.
final downloadsFolderProvider = Provider<Future<Directory> Function()>(
  (_) =>
      () async => Directory(
        '${(await getApplicationSupportDirectory()).path}/downloads',
      ),
);

/// Where the signed-in user's downloads are; null while nobody is.
final downloadStoreProvider = Provider<DownloadStore?>((ref) {
  final owner = ref.watch(downloadsOwnerProvider);
  if (owner == null) return null;
  return FileDownloadStore(
    ref.watch(downloadsFolderProvider),
    serverId: owner.serverId,
    userId: owner.userId,
  );
});

/// Whose downloads are shown. Not the whole session: another address of the
/// same server, or a new token, are no other owner.
final downloadsOwnerProvider = Provider<({String serverId, String userId})?>(
  (ref) => ref.watch(
    authControllerProvider.select(
      (auth) => switch (auth.value?.session) {
        final session? => (serverId: session.server.id, userId: session.userId),
        null => null,
      },
    ),
  ),
);

final downloadEngineProvider = Provider<DownloadEngine>(
  (ref) => platformDownloadEngine(ref.read(httpAdapterProvider)),
);

/// The server's side of downloads; null while nobody is signed in.
final downloadSourceProvider = Provider<DownloadSource?>((ref) {
  final session = ref.watch(
    authControllerProvider.select((auth) => auth.value?.session),
  );
  if (session == null) return null;
  // Read now, not when a call finishes (see library_repository.dart).
  final client = ref.read(clientInfoProvider.future);
  return JellyfinDownloadSource(
    session,
    () => client,
    onUnauthorized: ref.read(authControllerProvider.notifier).sessionExpired,
    onReachability: ref.read(connectionProvider.notifier).report,
    adapter: ref.read(httpAdapterProvider),
  );
});

/// Whether the server lets the user download. Yes when it cannot be asked:
/// what is here already is shown all the same.
final downloadsAllowedProvider = FutureProvider<bool>((ref) async {
  final source = ref.watch(downloadSourceProvider);
  return await source?.allowed() ?? true;
});
