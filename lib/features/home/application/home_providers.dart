import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../api/models/base_item_dto.dart';
import '../../../core/log.dart';
import '../../library/application/library_providers.dart';
import '../../offline/application/offline_providers.dart';
import '../../settings/application/settings_providers.dart';

/// Next up without the episodes Continue watching already has: 12.4 lists
/// an episode in progress in both, and home would show it twice.
final homeNextUpProvider = Provider.autoDispose<AsyncValue<List<BaseItemDto>>>((
  ref,
) {
  final resumed = {
    for (final item in ref.watch(resumeProvider).value ?? const <BaseItemDto>[])
      item.id,
  };
  return ref
      .watch(nextUpProvider)
      .whenData(
        (next) => [
          for (final e in next)
            if (!resumed.contains(e.id)) e,
        ],
      );
});

/// The libraries the user left out of "Latest" on the server, by id. Null
/// while the settings load; none when they cannot be had (every library
/// then gets its row).
final latestExcludedProvider = Provider.autoDispose<Set<String>?>((ref) {
  // Not the server's libraries: nothing to leave out, nobody to ask.
  if (ref.watch(offlineProvider)) return const {};
  final settings = ref.watch(userConfigurationProvider);
  if (settings case AsyncError(:final error)) {
    log.warning('home', 'no home settings: every Latest row shows', error);
    return const {};
  }
  return switch (settings.value) {
    final config? => {for (final id in config.latestItemsExcludes) sameId(id)},
    null => null,
  };
});

/// An id as the server may write it, with or without dashes, in either
/// case: compared as one.
String sameId(String id) => id.replaceAll('-', '').toLowerCase();
