import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../api/models/base_item_dto.dart';
import '../../../core/failure.dart';
import '../../../core/input_kind.dart';
import '../../../l10n/file_size.dart';
import '../../../l10n/l10n.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/error_retry.dart';
import '../../../widgets/focus_ring.dart';
import '../../../widgets/loading_ring.dart';
import '../../offline/application/offline_providers.dart';
import '../application/downloads_controller.dart';
import '../application/downloads_providers.dart';
import '../application/group_downloads.dart';
import '../data/download.dart';
import 'download_button.dart';
import 'download_labels.dart';

/// Whether a group's download is offered: some of it is here or on its way,
/// or the server can be asked for it and lets the user download.
bool groupOffered(WidgetRef ref, DownloadGroup group) =>
    ref.watch(downloadsSupportedProvider) &&
    (ref.watch(groupStatusProvider(group.id)).wanted > 0 ||
        (!ref.watch(offlineProvider) &&
            (ref.watch(downloadsAllowedProvider).value ?? false)));

/// On the page of a series, a season, an album or a folder of books: says
/// how its downloads go, and opens what can be done ([GroupDownloadSheet]).
/// Always asks first: a series can take many gigabytes.
class GroupDownloadButton extends ConsumerWidget {
  const GroupDownloadButton({
    super.key,
    required this.group,
    this.autofocus = false,
    this.iconOnly = false,
  });

  final DownloadGroup group;
  final bool autofocus;

  /// In an app bar: the label is the tooltip.
  final bool iconOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!groupOffered(ref, group)) return const SizedBox.shrink();
    final status = ref.watch(groupStatusProvider(group.id));
    final label = groupLabel(status, context.l10n);
    void open() => unawaited(GroupDownloadSheet.show(context, group));
    return iconOnly
        ? IconButton(
            key: DownloadButton.button,
            tooltip: label,
            icon: Icon(groupIcon(status)),
            onPressed: open,
          )
        : AppButton.secondary(
            key: DownloadButton.button,
            autofocus: autofocus,
            icon: groupIcon(status),
            label: label,
            onPressed: open,
          );
  }
}

/// What can be done about the downloads of a group: all of it, what is
/// missing, only the unwatched, each with what it takes; pause or go on,
/// cancel, remove.
class GroupDownloadSheet extends ConsumerWidget {
  const GroupDownloadSheet({super.key, required this.group});

  static const allItem = Key('download.group.all');
  static const unwatchedItem = Key('download.group.unwatched');
  static const pauseItem = Key('download.group.pause');
  static const resumeItem = Key('download.group.resume');
  static const cancelItem = Key('download.group.cancel');
  static const removeItem = Key('download.group.remove');
  static const confirmRemove = Key('download.group.remove.confirm');

  final DownloadGroup group;

  static Future<void> show(BuildContext context, DownloadGroup group) =>
      showModalBottomSheet<void>(
        context: context,
        useSafeArea: true,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (_) => GroupDownloadSheet(group: group),
      );

  /// "3 episodes · 4.2 GB"; without the size of what has none (books).
  static String _sum(
    DownloadGroup group,
    List<Download> files,
    AppLocalizations l10n,
  ) {
    final size = files.fold(0, (sum, d) => sum + (d.size ?? 0));
    return [
      groupCount(group.type, files.length, l10n),
      if (size > 0) fileSize(size, l10n),
    ].join(' · ');
  }

  /// Asks before several files go at once.
  Future<void> _remove(
    BuildContext page,
    DownloadsController downloads,
    List<Download> here,
  ) async {
    final l10n = page.l10n;
    final sure = await showDialog<bool>(
      context: page,
      builder: (context) => AlertDialog(
        title: Text(l10n.downloadRemove),
        content: Text(
          l10n.downloadGroupRemoveQuestion(_sum(group, here, l10n)),
        ),
        actions: [
          TextButton(
            autofocus: focusOnOpen(context),
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ).withFocusRing(context),
          TextButton(
            key: confirmRemove,
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.downloadsRemove),
          ).withFocusRing(context),
        ],
      ),
    );
    if (sure ?? false) await downloads.removeAll(here.map((d) => d.id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final status = ref.watch(groupStatusProvider(group.id));
    final downloads = ref.read(downloadsProvider.notifier);
    // As they are at the tap, not at this build.
    List<Download> mine(bool Function(Download d) which) => [
      for (final d in (ref.read(downloadsProvider).value ?? const {}).values)
        if (d.isOf(group.id) && which(d)) d,
    ];
    void close(Future<void> Function() act) {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      unawaited(() async {
        try {
          await act();
        } on Failure catch (e) {
          messenger.showSnackBar(SnackBar(content: Text(e.describe(l10n))));
        }
      }());
    }

    Future<void> each(
      bool Function(Download d) which,
      Future<void> Function(Iterable<String> ids) act,
    ) => act(mine(which).map((d) => d.id));

    final coming = status.stage == DownloadStage.queued;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              title: Text(
                group.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              subtitle: status.wanted == 0
                  ? null
                  : Text(groupLabel(status, l10n)),
            ),
            const Divider(height: 1),
            if (!ref.watch(offlineProvider))
              ..._toGet(context, ref, status, (files) {
                close(() => downloads.addAll(files));
              }),
            if (coming)
              ListTile(
                key: pauseItem,
                leading: const Icon(Icons.pause),
                title: Text(l10n.downloadPause),
                onTap: () => close(
                  () => each((d) => d.stage == .queued, downloads.pauseAll),
                ),
              ),
            if (status.stage case DownloadStage.paused || DownloadStage.failed)
              ListTile(
                key: resumeItem,
                leading: const Icon(Icons.play_arrow),
                title: Text(
                  status.stage == DownloadStage.paused
                      ? l10n.downloadResume
                      : l10n.retry,
                ),
                onTap: () =>
                    close(() => each((d) => !d.done, downloads.resumeAll)),
              ),
            if (status.here < status.wanted)
              ListTile(
                key: cancelItem,
                leading: const Icon(Icons.close),
                title: Text(l10n.downloadGroupCancel),
                onTap: () =>
                    close(() => each((d) => !d.done, downloads.removeAll)),
              ),
            if (status.here > 0)
              ListTile(
                key: removeItem,
                leading: const Icon(Icons.delete_outline),
                title: Text(l10n.downloadRemove),
                subtitle: Text(_sum(group, mine((d) => d.done), l10n)),
                onTap: () {
                  final page = Navigator.of(context).context;
                  close(() => _remove(page, downloads, mine((d) => d.done)));
                },
              ),
          ],
        ),
      ),
    );
  }

  /// What the server still has of it: all of it, or only the unwatched.
  List<Widget> _toGet(
    BuildContext context,
    WidgetRef ref,
    GroupStatus status,
    void Function(List<Download> files) get,
  ) {
    final l10n = context.l10n;
    final files = ref.watch(groupFilesProvider(group));
    switch (files) {
      case AsyncValue(value: final List<Download> files):
        // Told again when one comes or goes; what each does is not asked.
        ref.watch(groupStatusProvider(group.id));
        final known = ref.read(downloadsProvider).value ?? const {};
        final missing = [
          for (final d in files)
            if (!known.containsKey(d.id)) d,
        ];
        final unwatched = [
          for (final d in missing)
            if (!(d.item.userData?.played ?? false)) d,
        ];
        return [
          if (files.isEmpty) ListTile(title: Text(l10n.downloadGroupNone)),
          if (missing.isNotEmpty)
            ListTile(
              key: allItem,
              autofocus: focusOnOpen(context),
              leading: const Icon(Icons.download),
              title: Text(
                missing.length == files.length
                    ? l10n.downloadGroupAll
                    : l10n.downloadGroupMissing,
              ),
              subtitle: Text(_sum(group, missing, l10n)),
              onTap: () => get(missing),
            ),
          // A song counts as played once it was heard: no reason to leave
          // it out.
          if (group.type != BaseItemKind.musicAlbum &&
              unwatched.isNotEmpty &&
              unwatched.length < missing.length)
            ListTile(
              key: unwatchedItem,
              leading: const Icon(Icons.download),
              title: Text(
                group.type == BaseItemKind.folder
                    ? l10n.downloadGroupUnread
                    : l10n.downloadGroupUnwatched,
              ),
              subtitle: Text(_sum(group, unwatched, l10n)),
              onTap: () => get(unwatched),
            ),
        ];
      case AsyncValue(:final Object error):
        return [
          ErrorRetry(
            error: error,
            onRetry: () => ref.invalidate(groupFilesProvider(group)),
          ),
        ];
      default:
        return const [
          Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: LoadingRing()),
          ),
        ];
    }
  }
}
