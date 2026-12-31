import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/appearance.dart';
import '../../../l10n/l10n.dart';
import '../../downloads/application/downloads_controller.dart';
import '../../library/data/library_repository.dart';
import '../../server/application/connection_controller.dart';
import '../data/offline_library.dart';
import 'watch_log_controller.dart';

/// The ids of what is whole on this device, in one string: the same while
/// nothing comes or goes, whatever the downloads under way do.
final downloadedIdsProvider = Provider<String>(
  (ref) => ref.watch(
    downloadsProvider.select(
      (all) => [
        for (final d in (all.value ?? const {}).values)
          if (d.done) d.id,
      ].join('\n'),
    ),
  ),
);

/// Whether the app shows only what was downloaded: the server is away, and
/// there is something here. With nothing here, the screens stay as they are
/// and the strip says the app keeps trying.
final offlineProvider = Provider<bool>(
  (ref) =>
      !ref.watch(connectionProvider.select((c) => c.reachable)) &&
      ref.watch(downloadedIdsProvider).isNotEmpty,
);

/// What was downloaded, browsed as a library. Another one when a download
/// comes or goes: the lists load again.
final offlineLibraryProvider = Provider<LibraryRepository>((ref) {
  ref.watch(downloadedIdsProvider);
  final l10n = lookupAppLocalizations(ref.watch(appLanguageProvider).locale);
  return OfflineLibrary(
    (ref.read(downloadsProvider).value ?? const {}).values,
    log: () => ref.read(watchLogProvider.future),
    nameOf: (view) => switch (view) {
      OfflineView.movies => l10n.movies,
      OfflineView.shows => l10n.shows,
      OfflineView.music => l10n.downloadsMusic,
      OfflineView.books => l10n.downloadsBooks,
    },
  );
});
