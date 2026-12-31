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
import '../data/download.dart';
import 'download_button.dart';
import 'download_labels.dart';

/// Bytes free on the device: asked again when a download comes or goes.
final _freeSpaceProvider = FutureProvider.autoDispose<int?>((ref) async {
  ref.watch(
    downloadsProvider.select(
      (all) => (all.value ?? const {}).values.where((d) => d.done).length,
    ),
  );
  return ref.watch(downloadStoreProvider)?.freeSpace();
});

/// What is kept on this device: what is on its way first, then what is
/// here, by kind, with the room it takes.
class DownloadsScreen extends ConsumerWidget {
  const DownloadsScreen({super.key});

  static const removeAllButton = Key('downloads.removeAll');
  static const confirmRemoveAll = Key('downloads.removeAll.confirm');
  static Key row(String itemId) => Key('downloads.$itemId');
  static Key actionsOf(String itemId) => Key('downloads.$itemId.actions');

  Future<void> _removeAll(BuildContext context, WidgetRef ref) async {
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
            key: confirmRemoveAll,
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.downloadsRemoveAll),
          ).withFocusRing(context),
        ],
      ),
    );
    if (sure ?? false) await downloads.removeAll();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final downloads = ref.watch(downloadsProvider);
    final all = downloads.value ?? const {};
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.downloads),
        actions: [
          if (all.isNotEmpty)
            TextButton(
              key: removeAllButton,
              onPressed: () => unawaited(_removeAll(context, ref)),
              child: Text(l10n.downloadsRemoveAll),
            ).withFocusRing(context),
          const SizedBox(width: 8),
        ],
      ),
      body: switch (downloads) {
        AsyncData() => _list(context, ref, all.values.toList()),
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

  Widget _list(BuildContext context, WidgetRef ref, List<Download> all) {
    final l10n = context.l10n;
    final allowed = ref.watch(downloadsAllowedProvider).value ?? true;
    final free = ref.watch(_freeSpaceProvider).value;
    final used = fileSize(all.fold(0, (sum, d) => sum + d.received), l10n);
    final coming = [
      for (final d in all)
        if (!d.done) d,
    ]..sort((a, b) => a.added.compareTo(b.added));
    final here = [
      for (final d in all)
        if (d.done) d,
    ]..sort(_inOrder);
    List<Download> of(Set<BaseItemKind> kinds) => [
      for (final d in here)
        if (kinds.contains(d.item.type)) d,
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
    var first = true;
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
              for (final d in items)
                _Row(
                  key: row(d.id),
                  download: d,
                  autofocus:
                      focusOnOpen(context) &&
                      switch (first) {
                        true => !(first = false),
                        false => false,
                      },
                ),
            ],
        ],
      ),
    );
  }

  /// A series' episodes and an album's songs together and in order, the
  /// rest by name.
  static int _inOrder(Download a, Download b) {
    String group(BaseItemDto i) =>
        (i.seriesName ?? i.album ?? i.name).toLowerCase();
    final (x, y) = (a.item, b.item);
    for (final order in [
      group(x).compareTo(group(y)),
      (x.parentIndexNumber ?? 0).compareTo(y.parentIndexNumber ?? 0),
      (x.indexNumber ?? 0).compareTo(y.indexNumber ?? 0),
    ]) {
      if (order != 0) return order;
    }
    return x.name.toLowerCase().compareTo(y.name.toLowerCase());
  }
}

class _Row extends ConsumerWidget {
  const _Row({super.key, required this.download, required this.autofocus});

  final Download download;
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
    // What it is, then how it goes: on a phone both do not fit one line.
    final lines = [
      if (download.done)
        [?cardSubtitle(item, l10n), ?size].join(' · ')
      else ...[
        ?cardSubtitle(item, l10n),
        [downloadLabel(download, l10n), ?size].join(' · '),
      ],
    ];
    return ListTile(
      autofocus: autofocus,
      contentPadding: EdgeInsets.symmetric(
        horizontal: WindowSize.of(context).margin,
      ),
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
