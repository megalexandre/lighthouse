import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../api/models/base_item_dto.dart';
import '../../../core/input_kind.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/ticks.dart';
import '../../../core/window_size.dart';
import '../../../l10n/l10n.dart';
import '../../../router.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/error_retry.dart';
import '../../../widgets/focus_ring.dart';
import '../../../widgets/focus_traversal.dart';
import '../../../widgets/media_badge.dart';
import '../../../widgets/skeleton.dart';
import '../../library/application/library_providers.dart';
import '../../library/presentation/item_card.dart';
import 'item_header.dart';
import 'item_screen.dart';

/// Section title (if any), then [builder] for the list's loading/error/data
/// states.
class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.items,
    required this.onRetry,
    required this.builder,
    required this.skeleton,
  });

  final String? title;
  final AsyncValue<List<BaseItemDto>> items;
  final VoidCallback onRetry;
  final Widget Function(List<BaseItemDto> items) builder;

  /// The list's shape while it loads (inside a [Skeleton]).
  final Widget skeleton;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (title case final String title) ...[
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
      ],
      switch (items) {
        AsyncData(value: final items) when items.isEmpty => Text(
          context.l10n.nothingHere,
        ),
        AsyncData(value: final items) => builder(items),
        AsyncError(:final error) => ErrorRetry(error: error, onRetry: onRetry),
        _ => Skeleton(child: skeleton),
      },
    ],
  );
}

/// The widest a list row reads well: an episode's picture, the header's
/// text and the row's info button, which stays within reach of its text
/// however wide the window.
const _rowMaxWidth = ItemHeader.textWidth + 240 + 32;

Widget _atRowWidth(Widget child) => Align(
  alignment: Alignment.topLeft,
  child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: _rowMaxWidth),
    child: child,
  ),
);

/// [count] episode rows: two side by side where there is room for them (a
/// desktop window), so a wide window is filled instead of leaving its right
/// half empty and a season takes half the scrolling; one under another
/// below that, [compact] on a phone. Side by side they read across, 1 2
/// then 3 4, and the arrows follow (↓ the row under, → the info button,
/// then the next row).
class _EpisodeGrid extends StatelessWidget {
  const _EpisodeGrid({required this.count, required this.builder});

  final int count;
  final Widget Function(int index, {required bool compact}) builder;

  static const _gap = 32.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = WindowSize.ofWidth(constraints.maxWidth);
      if (!size.atLeast(WindowSize.large)) {
        final compact = size == WindowSize.compact;
        return _atRowWidth(
          Column(
            children: [
              for (var i = 0; i < count; i++) builder(i, compact: compact),
            ],
          ),
        );
      }
      return Column(
        children: [
          for (var i = 0; i < count; i += 2)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: builder(i, compact: false)),
                const SizedBox(width: _gap),
                Expanded(
                  child: i + 1 < count
                      ? builder(i + 1, compact: false)
                      : const SizedBox.shrink(),
                ),
              ],
            ),
        ],
      );
    },
  );
}

/// A series' episodes on its own page: its seasons as chips, then the
/// chosen season's episodes. It opens on the season of the episode the
/// series goes on with (the first season when there is none), so what is
/// next is in view.
class SeriesEpisodes extends ConsumerStatefulWidget {
  const SeriesEpisodes({super.key, required this.seriesId});

  final String seriesId;

  @override
  ConsumerState<SeriesEpisodes> createState() => _SeriesEpisodesState();
}

class _SeriesEpisodesState extends ConsumerState<SeriesEpisodes> {
  /// The season the user picked; until then, the next episode's.
  String? _picked;

  @override
  Widget build(BuildContext context) {
    final seriesId = widget.seriesId;
    final next = ref.watch(continueSeriesProvider(seriesId)).value;
    return _Section(
      title: context.l10n.episodes,
      items: ref.watch(seasonsProvider(seriesId)),
      onRetry: () => ref.invalidate(seasonsProvider(seriesId)),
      skeleton: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Bone(width: 120, height: 32, radius: context.tokens.radiusPill),
          const SizedBox(height: 8),
          _EpisodeGrid(
            count: 4,
            builder: (_, {required compact}) =>
                _EpisodeSkeleton(compact: compact),
          ),
        ],
      ),
      builder: (seasons) {
        final ids = {for (final s in seasons) s.id};
        final selected = switch ((_picked, next?.seasonId)) {
          (final String id, _) when ids.contains(id) => id,
          (_, final String id) when ids.contains(id) => id,
          _ => seasons.first.id,
        };
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FocusLane(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final season in seasons)
                    ChoiceChip(
                      key: ItemScreen.seasonKey(season.id),
                      label: Text(season.name),
                      selected: season.id == selected,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _picked = season.id),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            EpisodeList(
              seriesId: seriesId,
              seasonId: selected,
              titled: false,
              nextId: next?.id,
            ),
          ],
        );
      },
    );
  }
}

class EpisodeList extends ConsumerWidget {
  const EpisodeList({
    super.key,
    required this.seriesId,
    required this.seasonId,
    this.titled = true,
    this.nextId,
  });

  final String seriesId;
  final String seasonId;

  /// Under its own "Episodes" title (a season's page), or under the
  /// series' (whose page gives the title and the seasons).
  final bool titled;

  /// The episode the series goes on with, marked as next.
  final String? nextId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = episodesProvider((seriesId: seriesId, seasonId: seasonId));
    return _Section(
      title: titled ? context.l10n.episodes : null,
      items: ref.watch(provider),
      onRetry: () => ref.invalidate(provider),
      skeleton: _EpisodeGrid(
        count: 4,
        builder: (_, {required compact}) => _EpisodeSkeleton(compact: compact),
      ),
      builder: (episodes) => _EpisodeGrid(
        count: episodes.length,
        builder: (i, {required compact}) => _EpisodeTile(
          episode: episodes[i],
          next: episodes[i].id == nextId,
          compact: compact,
        ),
      ),
    );
  }
}

class _EpisodeTile extends StatelessWidget {
  const _EpisodeTile({
    required this.episode,
    this.next = false,
    this.compact = false,
  });

  final BaseItemDto episode;

  /// The one the series goes on with.
  final bool next;

  /// On a phone: a smaller picture with the name beside it, and the
  /// overview under both, so the text is not squeezed into a sliver beside
  /// a picture as wide as the desktop's.
  final bool compact;

  /// The picture's width, for the row and its skeleton.
  static double pictureWidth({required bool compact}) => compact ? 144 : 200;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = (episode.userData?.playedPercentage ?? 0) / 100;
    final number = episode.indexNumber;
    final radius = BorderRadius.circular(context.tokens.radiusMd);
    final width = pictureWidth(compact: compact);
    final picture = SizedBox(
      width: width,
      child: ClipRRect(
        borderRadius: radius,
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ItemImage(item: episode, width: width),
              if (next)
                Positioned(
                  top: 8,
                  left: 8,
                  child: MediaBadge(
                    key: ItemScreen.nextBadge,
                    context.l10n.nextEpisode,
                    highlight: true,
                  ),
                ),
              if (progress > 0)
                Align(
                  alignment: Alignment.bottomCenter,
                  child: LinearProgressIndicator(value: progress),
                ),
            ],
          ),
        ),
      ),
    );
    final name = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            number == null ? episode.name : '$number. ${episode.name}',
            style: theme.textTheme.titleMedium,
            maxLines: compact ? 2 : null,
            overflow: compact ? TextOverflow.ellipsis : null,
          ),
        ),
        if (episode.userData?.played ?? false)
          const Icon(
            Icons.check_circle_outline,
            key: ItemCard.watchedMark,
            size: 18,
          ),
      ],
    );
    final runtime = switch (episode.runTimeTicks) {
      final int ticks when ticks > 0 => Text(
        formatRuntime(ticksToDuration(ticks), context.l10n),
        style: theme.textTheme.bodySmall,
      ),
      _ => null,
    };
    final overview = switch (episode.overview) {
      final String overview when overview.isNotEmpty => Text(
        overview,
        maxLines: compact ? 2 : 3,
        overflow: TextOverflow.ellipsis,
      ),
      _ => null,
    };
    final body = compact
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  picture,
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [name, ?runtime],
                    ),
                  ),
                ],
              ),
              if (overview != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: overview,
                ),
            ],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              picture,
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [name, ?runtime, ?overview],
                ),
              ),
            ],
          );
    // The info button beside the row, not in it: ↓ goes from row to row,
    // → from a row to its button.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: FocusRing(
            borderRadius: radius,
            child: InkWell(
              key: ItemScreen.episodeKey(episode.id),
              borderRadius: radius,
              focusColor: Colors.transparent,
              // Plays at once, from where it was left: what a tap on an episode
              // is for. Its page is the info button's.
              onTap: () => context.push(
                Routes.play(episode.id, start: resumePosition(episode)),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: body,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: IconButton(
            key: ItemScreen.episodeInfoKey(episode.id),
            tooltip: context.l10n.details,
            icon: const Icon(Icons.info_outline),
            onPressed: () => context.push(Routes.item(episode.id)),
          ),
        ),
      ],
    );
  }
}

/// An [_EpisodeTile] while the season loads.
class _EpisodeSkeleton extends StatelessWidget {
  const _EpisodeSkeleton({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final width = _EpisodeTile.pictureWidth(compact: compact);
    final picture = Bone(
      width: width,
      height: width * 9 / 16,
      radius: context.tokens.radiusMd,
    );
    final name = [
      FractionallySizedBox(
        widthFactor: 0.5,
        child: Bone.text(context, text.titleMedium),
      ),
      Bone.text(context, text.bodySmall, width: 60),
    ];
    final overview = [
      Bone.text(context, text.bodyMedium),
      FractionallySizedBox(
        widthFactor: 0.7,
        child: Bone.text(context, text.bodyMedium),
      ),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: compact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    picture,
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: name,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ...overview,
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                picture,
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [...name, ...overview],
                  ),
                ),
              ],
            ),
    );
  }
}

class TrackList extends ConsumerWidget {
  const TrackList({super.key, required this.albumId});

  final String albumId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _atRowWidth(
    _Section(
      title: context.l10n.tracks,
      items: ref.watch(tracksProvider(albumId)),
      onRetry: () => ref.invalidate(tracksProvider(albumId)),
      skeleton: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Bone(width: 120, height: 40, radius: context.tokens.radiusMd),
          const SizedBox(height: 8),
          for (var i = 0; i < 6; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                children: [
                  const SizedBox(width: 48),
                  Expanded(
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: i.isEven ? 0.5 : 0.35,
                      child: Bone.text(
                        context,
                        Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                  ),
                  const Bone(width: 40, height: 12),
                ],
              ),
            ),
        ],
      ),
      builder: (tracks) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The album plays on from the chosen track (see PlayerScreen).
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppButton(
              key: ItemScreen.playButton,
              // On a TV an album's page opens with the focus here.
              autofocus: focusOnOpen(context),
              icon: Icons.play_arrow,
              label: context.l10n.play,
              onPressed: () => context.push(Routes.play(tracks.first.id)),
            ),
          ),
          for (final track in tracks)
            ListTile(
              key: ItemScreen.trackKey(track.id),
              contentPadding: EdgeInsets.zero,
              onTap: () => context.push(Routes.play(track.id)),
              leading: SizedBox(
                width: 32,
                child: Text(
                  track.indexNumber?.toString() ?? '',
                  textAlign: TextAlign.end,
                ),
              ),
              title: Text(track.name),
              trailing: track.runTimeTicks == null
                  ? null
                  : Text(
                      formatRuntime(
                        ticksToDuration(track.runTimeTicks!),
                        context.l10n,
                      ),
                    ),
            ),
        ],
      ),
    ),
  );
}
