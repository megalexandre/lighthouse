import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../api/models/base_item_dto.dart';
import '../../../core/input_kind.dart';
import '../../../core/window_size.dart';
import '../../../l10n/file_size.dart';
import '../../../l10n/l10n.dart';
import '../../../router.dart';
import '../../../widgets/error_retry.dart';
import '../../../widgets/focus_ring.dart';
import '../../../widgets/loading_ring.dart';
import '../../library/presentation/item_card.dart';
import '../application/downloads_controller.dart';
import '../application/downloads_providers.dart';
import '../application/group_downloads.dart';
import '../data/download.dart';
import 'download_button.dart';
import 'download_labels.dart';
import 'group_download.dart';

/// Bytes free on the device: asked again when a download comes or goes.
final _freeSpaceProvider = FutureProvider.autoDispose<int?>((ref) async {
  ref.watch(
    downloadsProvider.select(
      (all) => (all.value ?? const {}).values.where((d) => d.done).length,
    ),
  );
  return ref.watch(downloadStoreProvider)?.freeSpace();
});

/// A line of the screen: one download, or several of the same series, album
/// or folder of books as one line that opens.
typedef _Entry = ({DownloadGroup? group, List<Download> downloads});

/// What is kept on this device: what is on its way first, then what is
/// here, by kind, with the room it takes.
class DownloadsScreen extends ConsumerStatefulWidget {
  const DownloadsScreen({super.key});

  static const removeAllButton = Key('downloads.removeAll');
  static const confirmRemoveAll = Key('downloads.removeAll.confirm');
  static Key row(String itemId) => Key('downloads.$itemId');
  static Key actionsOf(String itemId) => Key('downloads.$itemId.actions');

  /// Pauses the group [id], or goes on with it.
  static Key pauseOf(String id) => Key('downloads.$id.pause');

  @override
  ConsumerState<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends ConsumerState<DownloadsScreen> {
  /// The groups that show what is in them.
  final _open = <String>{};

  Future<void> _removeAll() async {
    final downloads = ref.read(downloadsProvider.notifier);
    final l10n = context.l10n;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.downloadsRemoveAll),
        content: Text(l10n.downloadsRemoveAllQuestion),
        actions: [
          TextButton(
            autofocus: focusOnOpen(context),
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ).withFocusRing(context),
          TextButton(
            key: DownloadsScreen.confirmRemoveAll,
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.downloadsRemoveAll),
          ).withFocusRing(context),
        ],
      ),
    );
    if (sure ?? false) await downloads.removeAll();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final downloads = ref.watch(downloadsProvider);
    final all = downloads.value ?? const {};
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.downloads),
        actions: [
          if (all.isNotEmpty)
            TextButton(
              key: DownloadsScreen.removeAllButton,
              onPressed: () => unawaited(_removeAll()),
              child: Text(l10n.downloadsRemoveAll),
            ).withFocusRing(context),
          const SizedBox(width: 8),
        ],
      ),
      body: switch (downloads) {
        AsyncData() => _list(all.values.toList()),
        AsyncError(:final error) => Center(
          child: ErrorRetry(
            error: error,
            onRetry: () => ref.invalidate(downloadsProvider),
          ),
        ),
        _ => const Center(child: LoadingRing()),
      },
    );
  }

  /// [all] as lines: what belongs together in one, in its order.
  static List<_Entry> _entriesOf(List<Download> all) {
    final groups = <String, List<Download>>{};
    for (final d in all) {
      (groups[d.group?.id ?? d.id] ??= []).add(d);
    }
    return [
      for (final downloads in groups.values)
        (
          // One episode alone is shown as itself.
          group: downloads.length > 1 ? downloads.first.group : null,
          downloads: downloads..sort(_inOrder),
        ),
    ];
  }

  static String _nameOf(_Entry entry) =>
      (entry.group?.name ??
              entry.downloads.first.group?.name ??
              entry.downloads.first.item.name)
          .toLowerCase();

  static DateTime _askedFor(_Entry entry) => entry.downloads
      .map((d) => d.added)
      .reduce((a, b) => a.isBefore(b) ? a : b);

  Widget _list(List<Download> all) {
    final l10n = context.l10n;
    final allowed = ref.watch(downloadsAllowedProvider).value ?? true;
    final free = ref.watch(_freeSpaceProvider).value;
    final used = fileSize(all.fold(0, (sum, d) => sum + d.received), l10n);
    final entries = _entriesOf(all);
    final coming = [
      for (final e in entries)
        if (e.downloads.any((d) => !d.done)) e,
    ]..sort((a, b) => _askedFor(a).compareTo(_askedFor(b)));
    final here = [
      for (final e in entries)
        if (e.downloads.every((d) => d.done)) e,
    ]..sort((a, b) => _nameOf(a).compareTo(_nameOf(b)));
    List<_Entry> of(Set<BaseItemKind> kinds) => [
      for (final e in here)
        if (kinds.contains(e.downloads.first.item.type)) e,
    ];
    final sections = [
      (l10n.downloadsInProgress, coming),
      (l10n.downloadsMovies, of({BaseItemKind.movie, BaseItemKind.video})),
      (l10n.downloadsEpisodes, of({BaseItemKind.episode})),
      (l10n.downloadsMusic, of({BaseItemKind.audio})),
      (l10n.downloadsBooks, of({BaseItemKind.book})),
    ];
    final margin = WindowSize.of(context).margin;
    final text = Theme.of(context).textTheme;
    // On a TV, the first line.
    var first = focusOnOpen(context);
    bool takesFocus() {
      final takes = first;
      first = false;
      return takes;
    }

    return SafeArea(
      top: false,
      bottom: false,
      child: ListView(
        padding: EdgeInsets.only(
          top: 8,
          bottom: margin + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          if (!allowed)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: margin, vertical: 8),
              child: Text(l10n.downloadsNotAllowed),
            ),
          if (all.isEmpty)
            Padding(
              padding: EdgeInsets.all(margin),
              child: Text(allowed ? l10n.downloadsEmpty : ''),
            )
          else
            Padding(
              padding: EdgeInsets.symmetric(horizontal: margin, vertical: 8),
              child: Text(
                free == null
                    ? l10n.downloadsUsed(used)
                    : l10n.downloadsSpace(used, fileSize(free, l10n)),
                style: text.bodyMedium,
              ),
            ),
          for (final (title, items) in sections)
            if (items.isNotEmpty) ...[
              Padding(
                padding: EdgeInsets.fromLTRB(margin, 16, margin, 4),
                child: Text(title, style: text.titleMedium),
              ),
              for (final (:group, :downloads) in items) ...[
                if (group != null)
                  _GroupRow(
                    key: DownloadsScreen.row(group.id),
                    group: group,
                    downloads: downloads,
                    open: _open.contains(group.id),
                    autofocus: takesFocus(),
                    onTap: () => setState(() {
                      if (!_open.remove(group.id)) _open.add(group.id);
                    }),
                  ),
                if (group == null || _open.contains(group.id))
                  for (final d in downloads)
                    _Row(
                      key: DownloadsScreen.row(d.id),
                      download: d,
                      inGroup: group != null,
                      autofocus: takesFocus(),
                    ),
              ],
            ],
        ],
      ),
    );
  }

  /// Episodes by season, songs by disc, the rest by name.
  static int _inOrder(Download a, Download b) {
    final (x, y) = (a.item, b.item);
    for (final order in [
      (x.parentIndexNumber ?? 0).compareTo(y.parentIndexNumber ?? 0),
      (x.indexNumber ?? 0).compareTo(y.indexNumber ?? 0),
    ]) {
      if (order != 0) return order;
    }
    return x.name.toLowerCase().compareTo(y.name.toLowerCase());
  }
}

/// Several downloads of the same series, album or folder of books: how they
/// go together. A tap shows them.
class _GroupRow extends ConsumerWidget {
  const _GroupRow({
    super.key,
    required this.group,
    required this.downloads,
    required this.open,
    required this.autofocus,
    required this.onTap,
  });

  final DownloadGroup group;
  final List<Download> downloads;
  final bool open;
  final bool autofocus;
  final VoidCallback onTap;

  /// By size, when it is known of all; else by how many are here.
  double _progress(GroupStatus status) {
    final sizes = [for (final d in downloads) d.size ?? 0];
    if (sizes.contains(0)) return status.here / status.wanted;
    final received = downloads.fold(0, (sum, d) => sum + d.received);
    return (received / sizes.fold(0, (a, b) => a + b)).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final controller = ref.read(downloadsProvider.notifier);
    final status = groupStatusOf(downloads);
    final done = status.stage == DownloadStage.done;
    final size = downloads.fold(0, (sum, d) => sum + (d.size ?? 0));
    Iterable<String> idsOf(bool Function(Download d) which) => [
      for (final d in downloads)
        if (which(d)) d.id,
    ];
    return Semantics(
      expanded: open,
      child: ListTile(
        autofocus: autofocus,
        contentPadding: EdgeInsets.symmetric(
          horizontal: WindowSize.of(context).margin,
        ),
        leading: Icon(open ? Icons.expand_less : Icons.expand_more),
        title: Text(group.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              [
                done
                    ? groupCount(group.type, status.here, l10n)
                    : groupLabel(status, l10n),
                if (size > 0) fileSize(size, l10n),
              ].join(' · '),
            ),
            if (!done)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: LinearProgressIndicator(value: _progress(status)),
              ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (status.stage == DownloadStage.queued)
              IconButton(
                key: DownloadsScreen.pauseOf(group.id),
                tooltip: l10n.downloadPause,
                icon: const Icon(Icons.pause),
                onPressed: () => unawaited(
                  controller.pauseAll(idsOf((d) => d.stage == .queued)),
                ),
              )
            else if (!done)
              IconButton(
                key: DownloadsScreen.pauseOf(group.id),
                tooltip: status.stage == DownloadStage.paused
                    ? l10n.downloadResume
                    : l10n.retry,
                icon: const Icon(Icons.play_arrow),
                onPressed: () =>
                    unawaited(controller.resumeAll(idsOf((d) => !d.done))),
              ),
            IconButton(
              key: DownloadsScreen.actionsOf(group.id),
              tooltip: l10n.downloadGroupOptions,
              icon: const Icon(Icons.more_vert),
              onPressed: () =>
                  unawaited(GroupDownloadSheet.show(context, group)),
            ),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}

class _Row extends ConsumerWidget {
  const _Row({
    super.key,
    required this.download,
    required this.autofocus,
    this.inGroup = false,
  });

  final Download download;

  /// Under its series, its album or its folder, which is not named again.
  final bool inGroup;
  final bool autofocus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final item = download.item;
    final downloads = ref.read(downloadsProvider.notifier);
    final size = switch (download.size) {
      final int size => fileSize(size, l10n),
      null => null,
    };
    final what = inGroup ? episodeNumber(item, l10n) : cardSubtitle(item, l10n);
    // What it is, then how it goes: on a phone both do not fit one line.
    final lines = [
      if (download.done)
        [?what, ?size].join(' · ')
      else ...[
        ?what,
        [downloadLabel(download, l10n), ?size].join(' · '),
      ],
    ];
    return ListTile(
      autofocus: autofocus,
      contentPadding: EdgeInsets.symmetric(
        horizontal: WindowSize.of(context).margin,
      ).copyWith(left: WindowSize.of(context).margin + (inGroup ? 40 : 0)),
      leading: Icon(downloadIcon(download)),
      title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final line in lines) Text(line),
          if (download.problem case final DownloadProblem problem)
            Text(problemText(problem, l10n)),
          if (!download.done)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: LinearProgressIndicator(value: download.progress ?? 0),
            ),
        ],
      ),
      trailing: download.done
          ? IconButton(
              key: DownloadsScreen.actionsOf(item.id),
              tooltip: l10n.downloadRemove,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => unawaited(DownloadSheet.show(context, item)),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                download.stage == DownloadStage.queued
                    ? IconButton(
                        key: DownloadsScreen.actionsOf(item.id),
                        tooltip: l10n.downloadPause,
                        icon: const Icon(Icons.pause),
                        onPressed: () => unawaited(downloads.pause(item.id)),
                      )
                    : IconButton(
                        key: DownloadsScreen.actionsOf(item.id),
                        tooltip: download.stage == DownloadStage.paused
                            ? l10n.downloadResume
                            : l10n.retry,
                        icon: const Icon(Icons.play_arrow),
                        onPressed: () => unawaited(downloads.resume(item.id)),
                      ),
                IconButton(
                  tooltip: l10n.downloadCancel,
                  icon: const Icon(Icons.close),
                  onPressed: () => unawaited(downloads.remove(item.id)),
                ),
              ],
            ),
      onTap: () => context.push(Routes.item(item.id)),
    );
  }
}
