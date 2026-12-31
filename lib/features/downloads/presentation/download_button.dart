import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../api/models/base_item_dto.dart';
import '../../../core/failure.dart';
import '../../../core/input_kind.dart';
import '../../../l10n/l10n.dart';
import '../../../widgets/app_button.dart';
import '../application/downloads_controller.dart';
import '../application/downloads_providers.dart';
import '../application/group_downloads.dart';
import '../data/download.dart';
import 'download_labels.dart';
import 'group_download.dart';

/// Whether [item]'s download is offered: it is here or on its way, or the
/// server gives the user its file.
bool _offered(WidgetRef ref, BaseItemDto item) =>
    ref.watch(downloadsSupportedProvider) &&
    (ref.watch(downloadProvider(item.id)) != null ||
        (item.canDownload ?? false));

/// Starts the download of [item], or says why it cannot.
Future<void> _start(
  ScaffoldMessengerState messenger,
  AppLocalizations l10n,
  DownloadsController downloads,
  BaseItemDto item,
) async {
  try {
    await downloads.add(item);
  } on Failure catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.describe(l10n))));
  }
}

/// On an item's page: downloads it, then shows how that goes; a tap then
/// opens what can be done about it ([DownloadSheet]).
///
/// Of a series or a season, all its episodes: see [GroupDownloadButton].
class DownloadButton extends ConsumerStatefulWidget {
  const DownloadButton({super.key, required this.item});

  static const button = Key('item.download');

  final BaseItemDto item;

  @override
  ConsumerState<DownloadButton> createState() => _DownloadButtonState();
}

class _DownloadButtonState extends ConsumerState<DownloadButton> {
  /// Asking the server for it: a second tap would do nothing.
  bool _starting = false;

  Future<void> _tap() async {
    // As it is at the tap, not at this build.
    if (ref.read(downloadProvider(widget.item.id)) != null) {
      return DownloadSheet.show(context, widget.item);
    }
    setState(() => _starting = true);
    await _start(
      ScaffoldMessenger.of(context),
      context.l10n,
      ref.read(downloadsProvider.notifier),
      widget.item,
    );
    if (mounted) setState(() => _starting = false);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    if (groupOf(item) case final DownloadGroup group) {
      return GroupDownloadButton(group: group);
    }
    if (!_offered(ref, item)) return const SizedBox.shrink();
    final download = ref.watch(downloadProvider(item.id));
    final l10n = context.l10n;
    return AppButton.secondary(
      key: DownloadButton.button,
      icon: download == null ? Icons.download : downloadIcon(download),
      label: download == null
          ? downloadOffer(DownloadsController.sizeOf(item), l10n)
          : downloadLabel(download, l10n),
      onPressed: _starting ? null : () => unawaited(_tap()),
    );
  }
}

/// The same in a card's sheet (CardActions), which closes on it.
class DownloadTile extends ConsumerWidget {
  const DownloadTile({super.key, required this.item});

  static const tile = Key('card.actions.download');

  final BaseItemDto item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (groupOf(item) case final DownloadGroup group) {
      if (!groupOffered(ref, group)) return const SizedBox.shrink();
      final status = ref.watch(groupStatusProvider(group.id));
      return ListTile(
        key: tile,
        leading: Icon(groupIcon(status)),
        title: Text(groupLabel(status, context.l10n)),
        onTap: () {
          final page = Navigator.of(context)..pop();
          unawaited(GroupDownloadSheet.show(page.context, group));
        },
      );
    }
    if (!_offered(ref, item)) return const SizedBox.shrink();
    final download = ref.watch(downloadProvider(item.id));
    final l10n = context.l10n;
    return ListTile(
      key: tile,
      leading: Icon(download == null ? Icons.download : downloadIcon(download)),
      title: Text(
        download == null
            ? downloadOffer(DownloadsController.sizeOf(item), l10n)
            : downloadLabel(download, l10n),
      ),
      onTap: () {
        final messenger = ScaffoldMessenger.of(context);
        final downloads = ref.read(downloadsProvider.notifier);
        final known = ref.read(downloadProvider(item.id)) != null;
        final page = Navigator.of(context)..pop();
        unawaited(
          known
              ? DownloadSheet.show(page.context, item)
              : _start(messenger, l10n, downloads, item),
        );
      },
    );
  }
}

/// What can be done about a download: pause or go on, cancel, remove.
class DownloadSheet extends ConsumerWidget {
  const DownloadSheet({super.key, required this.item});

  static const pauseItem = Key('download.pause');
  static const resumeItem = Key('download.resume');
  static const removeItem = Key('download.remove');

  final BaseItemDto item;

  static Future<void> show(BuildContext context, BaseItemDto item) =>
      showModalBottomSheet<void>(
        context: context,
        useSafeArea: true,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (_) => DownloadSheet(item: item),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final download = ref.watch(downloadProvider(item.id));
    final l10n = context.l10n;
    final downloads = ref.read(downloadsProvider.notifier);
    void close(Future<void> Function(String id) act) {
      Navigator.of(context).pop();
      unawaited(act(item.id));
    }

    final stage = download?.stage;
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            title: Text(
              item.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            subtitle: download == null
                ? null
                : Text(switch (download.problem) {
                    final DownloadProblem problem => problemText(problem, l10n),
                    null => downloadLabel(download, l10n),
                  }),
          ),
          const Divider(height: 1),
          if (stage == DownloadStage.queued)
            ListTile(
              key: pauseItem,
              autofocus: focusOnOpen(context),
              leading: const Icon(Icons.pause),
              title: Text(l10n.downloadPause),
              onTap: () => close(downloads.pause),
            ),
          if (stage == DownloadStage.paused || stage == DownloadStage.failed)
            ListTile(
              key: resumeItem,
              autofocus: focusOnOpen(context),
              leading: const Icon(Icons.download),
              title: Text(
                stage == DownloadStage.paused
                    ? l10n.downloadResume
                    : l10n.retry,
              ),
              onTap: () => close(downloads.resume),
            ),
          if (download != null)
            ListTile(
              key: removeItem,
              autofocus: download.done && focusOnOpen(context),
              leading: const Icon(Icons.delete_outline),
              title: Text(
                download.done ? l10n.downloadRemove : l10n.downloadCancel,
              ),
              onTap: () => close(downloads.remove),
            ),
        ],
      ),
    );
  }
}
