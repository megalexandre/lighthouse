import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../library/application/library_providers.dart';
import '../../offline/application/watch_log_controller.dart';
import '../../player/application/play_queue.dart';
import '../../search/presentation/search_screen.dart';
import '../../settings/application/settings_providers.dart';
import 'connection_controller.dart';

/// Loads everything again once the server is back ([reloadAfterOutage]). The
/// app listens to it. Not the connection's own work: what it reloads depends
/// on the connection (the library is another one without it).
final reloadAfterOutageProvider = Provider<void>((ref) {
  ref.listen(connectionProvider.select((c) => c.reachable), (was, reachable) {
    if (reachable && !(was ?? true)) reloadAfterOutage(ref);
  });
});

/// The server is back: everything shown may have failed or be stale, so it
/// loads again, and what was watched and read while it was away goes now.
void reloadAfterOutage(Ref ref) {
  ref
    ..invalidate(userViewsProvider)
    ..invalidate(resumeProvider)
    ..invalidate(resumeBooksProvider)
    ..invalidate(nextUpProvider)
    ..invalidate(continueSeriesProvider)
    ..invalidate(latestProvider)
    ..invalidate(itemProvider)
    ..invalidate(libraryControllerProvider)
    ..invalidate(seasonsProvider)
    ..invalidate(episodesProvider)
    ..invalidate(tracksProvider)
    ..invalidate(searchResultsProvider)
    ..invalidate(playNeighborsProvider)
    ..invalidate(userConfigurationProvider)
    ..invalidate(languagesProvider);
  sendPending(ref);
}

/// What was watched and read that could not be sent goes now: the server
/// answers again, or never stopped (a call failed on a shaky
/// network while the server was there).
void sendPending(Ref ref) {
  unawaited(ref.read(watchLogProvider.notifier).sync());
}
