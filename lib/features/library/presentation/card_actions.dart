import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../api/models/base_item_dto.dart';
import '../../../core/input_kind.dart';
import '../../../l10n/l10n.dart';
import '../../../router.dart';
import '../../downloads/data/download.dart';
import '../../downloads/presentation/download_button.dart';
import '../../downloads/presentation/group_download.dart';
import '../application/library_providers.dart';
import 'card_popover.dart';
import 'item_card.dart';

/// What a long press on a card offers on touch, where there is no hover
/// panel (CardPopover): the main action (play, resume, read, episodes),
/// watched or not, off Continue watching (from that row), its download, and
/// the details page. Also on a remote (the center held, the menu key) and a right
/// click.
class CardActions extends ConsumerStatefulWidget {
  const CardActions({super.key, required this.item, this.leavesResume = false});

  final BaseItemDto item;

  /// The card is in Continue watching: the sheet can take it off.
  final bool leavesResume;

  static const mainButton = Key('card.actions.main');
  static const watchedButton = Key('card.actions.watched');
  static const leaveResumeButton = Key('card.actions.leaveResume');
  static const detailsButton = Key('card.actions.details');

  /// Whether a long press on [item]'s card opens the sheet: what the hover
  /// panel is for.
  static bool offeredFor(BaseItemDto item) => switch (item.type) {
    BaseItemKind.movie ||
    BaseItemKind.episode ||
    BaseItemKind.series ||
    BaseItemKind.video ||
    BaseItemKind.book => true,
    _ => false,
  };

  /// The same with what [ref] knows: an album or a series of books has no
  /// hover panel, but is downloaded from its card, too.
  static bool offeredOn(WidgetRef ref, BaseItemDto item) =>
      offeredFor(item) ||
      switch (item.type) {
            BaseItemKind.musicAlbum => true,
            BaseItemKind.folder =>
              ref.watch(bookSeriesProvider(item.id)).value != null,
            _ => false,
          } &&
          groupOffered(ref, groupOf(item)!);

  static Future<void> show(
    BuildContext context,
    BaseItemDto item, {
    bool leavesResume = false,
  }) => showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    // As tall as its actions: the default cap (9/16 of the window)
    // cuts them on a TV, 540 tall less its overscan.
    isScrollControlled: true,
    builder: (_) => CardActions(item: item, leavesResume: leavesResume),
  );

  @override
  ConsumerState<CardActions> createState() => _CardActionsState();
}

class _CardActionsState extends ConsumerState<CardActions> {
  bool _saving = false;

  /// The sheet closes, then [route] opens on the page.
  void _go(String route) {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    unawaited(router.push(route));
  }

  Future<void> _setWatched({required bool watched}) async {
    setState(() => _saving = true);
    await setWatched(context, ref, widget.item, watched: watched);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    // The item as the server has it now (its watch state may have changed).
    final item = ref.watch(itemProvider(widget.item.id)).value ?? widget.item;
    final l10n = context.l10n;
    final played = item.userData?.played ?? false;
    final main = cardMainAction(item, l10n, next: cardNextEpisode(ref, item));
    final subtitle = cardSubtitle(item, l10n);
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
            subtitle: subtitle == null ? null : Text(subtitle),
          ),
          const Divider(height: 1),
          // An album or a series of books opens as a page of its own.
          if (CardActions.offeredFor(item)) ...[
            ListTile(
              key: CardActions.mainButton,
              // On a TV the sheet opens with the focus on it.
              autofocus: focusOnOpen(context),
              leading: Icon(main.icon),
              title: Text(main.label),
              onTap: () => _go(main.route),
            ),
            ListTile(
              key: CardActions.watchedButton,
              enabled: !_saving,
              leading: Icon(played ? Icons.remove_done : Icons.check),
              title: Text(played ? l10n.markUnwatched : l10n.markWatched),
              onTap: () => unawaited(_setWatched(watched: !played)),
            ),
          ],
          if (widget.leavesResume)
            ListTile(
              key: CardActions.leaveResumeButton,
              leading: const Icon(Icons.playlist_remove),
              title: Text(l10n.removeFromResume),
              onTap: () {
                // It reads the context before the sheet goes.
                unawaited(leaveResume(context, item));
                Navigator.of(context).pop();
              },
            ),
          DownloadTile(item: item),
          ListTile(
            key: CardActions.detailsButton,
            leading: const Icon(Icons.info_outline),
            title: Text(l10n.details),
            autofocus: !CardActions.offeredFor(item) && focusOnOpen(context),
            onTap: () => _go(
              item.type.isFolder
                  ? Routes.library(item.id)
                  : Routes.item(item.id),
            ),
          ),
        ],
      ),
    );
  }
}
