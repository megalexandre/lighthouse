import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../api/models/base_item_dto.dart';
import '../../../core/window_size.dart';
import '../../../l10n/l10n.dart';
import '../../../widgets/error_retry.dart';
import '../../home/presentation/home_screen.dart';
import '../../library/application/library_providers.dart';
import 'cast_row.dart';
import 'item_actions.dart';
import 'item_backdrop.dart';
import 'item_children.dart';
import 'item_header.dart';

/// Detail page of one item: picture, facts and overview, then what is
/// inside it (seasons of a series, episodes of a season, tracks of an
/// album).
class ItemScreen extends ConsumerWidget {
  const ItemScreen({super.key, required this.itemId});

  static const title = Key('item.title');
  static const seriesLink = Key('item.series');
  static const playButton = Key('item.play');
  static const resumeButton = Key('item.resume');
  static const watchedButton = Key('item.watched');
  static const readButton = Key('item.read');
  static Key episodeKey(String id) => Key('episode.$id');

  /// The button on an episode's row that opens its page (a tap on the row
  /// plays it).
  static Key episodeInfoKey(String id) => Key('episodeInfo.$id');
  static Key trackKey(String id) => Key('track.$id');

  /// A season's chip on its series' page.
  static Key seasonKey(String id) => Key('season.$id');

  /// The mark on the episode a series goes on with.
  static const nextBadge = Key('episode.next');
  static const similarRow = Key('item.similar');

  final String itemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watch(itemProvider(itemId));
    final margin = WindowSize.of(context).margin;
    return Scaffold(
      appBar: AppBar(title: Text(item.value?.name ?? '')),
      body: switch (item) {
        // Clear of a notch at the sides; the gesture bar is scrolled past.
        AsyncData(value: final item) => SafeArea(
          top: false,
          bottom: false,
          child: ListView(
            padding: EdgeInsets.only(
              bottom: margin + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              ItemBackdrop(
                item: item,
                child: Padding(
                  padding: EdgeInsets.all(margin).copyWith(bottom: 32),
                  child: ItemHeader(item: item, actions: _actions(item)),
                ),
              ),
              if (_children(item) case final Widget children)
                Padding(
                  padding: EdgeInsets.fromLTRB(margin, 0, margin, 32),
                  // A row's info button within reach of its text, however
                  // wide the window.
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: ItemHeader.textWidth + 240 + 32,
                      ),
                      child: children,
                    ),
                  ),
                ),
              CastRow(item: item),
              if (item.type case BaseItemKind.movie || BaseItemKind.series)
                ItemRow(
                  key: similarRow,
                  title: context.l10n.moreLikeThis,
                  items: ref.watch(similarProvider(item.id)),
                  onRetry: () => ref.invalidate(similarProvider(item.id)),
                ),
            ],
          ),
        ),
        AsyncError(:final error) => Center(
          child: ErrorRetry(
            error: error,
            onRetry: () => ref.invalidate(itemProvider(itemId)),
          ),
        ),
        _ => ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.all(margin),
          children: const [ItemHeaderSkeleton()],
        ),
      },
    );
  }

  /// Play, Read, watched: whichever [item] has.
  static Widget? _actions(BaseItemDto item) => switch (item.type) {
    BaseItemKind.series => PlayButtons(item: item),
    BaseItemKind.book => ReadButtons(item: item),
    _ when isPlayable(item) => PlayButtons(item: item),
    _ => null,
  };

  /// What is inside [item]: a series' episodes by season, a season's
  /// episodes, an album's tracks.
  static Widget? _children(BaseItemDto item) => switch (item.type) {
    BaseItemKind.series => SeriesEpisodes(seriesId: item.id),
    BaseItemKind.season when item.seriesId != null => EpisodeList(
      seriesId: item.seriesId!,
      seasonId: item.id,
    ),
    BaseItemKind.musicAlbum => TrackList(albumId: item.id),
    _ => null,
  };
}

/// Whether [item] opens in the player (series, seasons and albums list
/// what to play instead).
bool isPlayable(BaseItemDto item) => switch (item.type) {
  BaseItemKind.movie ||
  BaseItemKind.episode ||
  BaseItemKind.video ||
  BaseItemKind.audio => true,
  _ => false,
};
