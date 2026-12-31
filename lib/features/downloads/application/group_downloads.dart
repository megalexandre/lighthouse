import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../library/application/library_providers.dart';
import '../data/download.dart';
import 'downloads_controller.dart';
import 'downloads_providers.dart';

/// How the downloads of a group are doing, together. A record: whoever
/// watches it is only told when something shown changes, not of every
/// piece of a file.
typedef GroupStatus = ({
  /// How many are whole.
  int here,

  /// How many are wanted, those included.
  int wanted,

  /// What they are doing as one: on its way while any is, else paused, else
  /// failed, else done.
  DownloadStage stage,
  Activity activity,
});

GroupStatus groupStatusOf(Iterable<Download> downloads) {
  final stages = {for (final d in downloads) d.stage};
  final activities = {
    for (final d in downloads)
      if (d.stage == DownloadStage.queued) d.activity,
  };
  return (
    here: downloads.where((d) => d.done).length,
    wanted: downloads.length,
    stage: const [
      DownloadStage.queued,
      DownloadStage.paused,
      DownloadStage.failed,
    ].firstWhere(stages.contains, orElse: () => DownloadStage.done),
    activity: const [
      Activity.running,
      Activity.waitingForWifi,
    ].firstWhere(activities.contains, orElse: () => Activity.waiting),
  );
}

/// The user's downloads of the group with that id.
final groupStatusProvider = Provider.autoDispose.family<GroupStatus, String>(
  (ref, id) => ref.watch(
    downloadsProvider.select(
      (all) => groupStatusOf(
        (all.value ?? const {}).values.where((d) => d.isOf(id)),
      ),
    ),
  ),
);

/// What the server has to download of a group, with sizes. Asked for when
/// the user is about to choose, not with every page: a long series is a
/// long answer.
final groupFilesProvider = FutureProvider.autoDispose
    .family<List<Download>, DownloadGroup>((ref, group) async {
      // Which are watched, for "only the unwatched".
      ref.watch(watchStateProvider);
      final source = ref.watch(downloadSourceProvider);
      return await source?.filesIn(group) ?? const [];
    });
