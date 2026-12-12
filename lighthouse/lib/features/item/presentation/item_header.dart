import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../api/models/base_item_dto.dart';
import '../../../api/models/media_stream.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/ticks.dart';
import '../../../core/window_size.dart';
import '../../../l10n/l10n.dart';
import '../../../router.dart';
import '../../../widgets/focus_ring.dart';
import '../../../widgets/media_badge.dart';
import '../../../widgets/skeleton.dart';
import '../../library/presentation/item_card.dart';
import 'item_screen.dart';

/// The file's technical labels, as the design system shows them: its
/// resolution (4K, 1080P, 720P), dynamic range (HDR10, DOLBY VISION, HLG),
/// surround sound (5.1, 7.1) and CC when it has subtitles.
List<String> technicalBadges(BaseItemDto item) {
  final streams = item.mediaStreams;
  final video = streams
      .where((s) => s.type == MediaStreamType.video)
      .firstOrNull;
  final channels = streams
      .where((s) => s.type == MediaStreamType.audio)
      .map((s) => s.channels ?? 0)
      .fold(0, (a, b) => a > b ? a : b);
  return [
    if (video?.width case final int w)
      if (w >= 3200)
        '4K'
      else if (w >= 1800)
        '1080P'
      else if (w >= 1200)
        '720P',
    if (video?.videoRangeType case final String range)
      if (range.startsWith('DOVI'))
        'Dolby Vision'
      else if (range.startsWith('HDR10'))
        'HDR10'
      else if (range == 'HLG')
        'HLG',
    if (channels >= 8) '7.1' else if (channels >= 6) '5.1',
    if (streams.any((s) => s.type == MediaStreamType.subtitle)) 'CC',
  ];
}

/// Year · 1h 32m · rating, whichever are known. A series gives the years
/// it ran (2020–2023, 2020–present), a season how many episodes it has.
String itemFacts(BaseItemDto item, AppLocalizations l10n) => [
  ?episodeNumber(item, l10n),
  ?_years(item, l10n),
  if (item.childCount case final int count
      when count > 0 && item.type == BaseItemKind.season)
    l10n.episodeCount(count),
  // A book's "length" is its page count in server units, not a time.
  if (item.runTimeTicks case final int ticks
      when ticks > 0 && item.type != BaseItemKind.book)
    formatRuntime(ticksToDuration(ticks), l10n),
  ?item.officialRating,
].join(' · ');

String? _years(BaseItemDto item, AppLocalizations l10n) {
  final start = item.productionYear;
  if (start == null) return null;
  if (item.type != BaseItemKind.series) return '$start';
  if (item.status == 'Continuing') return l10n.yearsOngoing('$start');
  return switch (item.endDate?.year) {
    final int end when end > start => '$start–$end',
    _ => '$start',
  };
}

/// The names of [item]'s people of [type] (Director, Writer), each once.
List<String> peopleOf(BaseItemDto item, String type) => {
  for (final p in item.people)
    if (p.type == type) p.name,
}.toList();

/// The item's poster beside its text: the name and the facts, then
/// [actions] (Play, Read, watched), then the rest (badges, tagline,
/// overview, studio and people), so the actions are in view without a
/// scroll. On a phone the poster is small, beside the name and the facts,
/// and the rest runs below at full width.
class ItemHeader extends StatelessWidget {
  const ItemHeader({super.key, required this.item, this.actions});

  final BaseItemDto item;
  final Widget? actions;

  /// The poster's width on a phone (at most a third of the width).
  static const compactPosterWidth = 128.0;

  /// Smaller in a short window (a phone on its side), so the actions under
  /// the header are in view.
  static const shortPosterWidth = 88.0;

  /// The text's widest, beside the poster.
  static const textWidth = 880.0;

  static const rating = Key('item.rating');
  static const details = Key('item.details');

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      // A short window (a phone on its side) has no height for the large
      // poster either.
      final wide =
          WindowSize.ofWidth(constraints.maxWidth).atLeast(WindowSize.medium) &&
          !WindowSize.isShort(context);
      final actions = switch (this.actions) {
        final Widget a => Padding(
          padding: EdgeInsets.only(top: wide ? 24 : 20),
          child: a,
        ),
        null => null,
      };
      if (!wide) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Poster(
                  item: item,
                  width: math.min(
                    WindowSize.isShort(context)
                        ? shortPosterWidth
                        : compactPosterWidth,
                    constraints.maxWidth / 3,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _HeaderText(item: item, part: _Part.top),
                ),
              ],
            ),
            ?actions,
            _HeaderText(item: item, part: _Part.rest),
          ],
        );
      }
      final poster = _Poster(item: item, width: 240);
      // Lines of overview a reader can follow, however wide the window.
      final text = Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ItemHeader.textWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _HeaderText(item: item, part: _Part.top, wide: true),
              ?actions,
              _HeaderText(item: item, part: _Part.rest, wide: true),
            ],
          ),
        ),
      );
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          poster,
          const SizedBox(width: 32),
          Expanded(child: text),
        ],
      );
    },
  );
}

/// The item's picture, rounded as its card is.
class _Poster extends StatelessWidget {
  const _Poster({required this.item, required this.width});

  final BaseItemDto item;
  final double width;

  @override
  Widget build(BuildContext context) {
    final aspect = cardAspectRatio(item.type);
    return SizedBox(
      width: width,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(
          aspect < 1 ? context.tokens.radiusSm : context.tokens.radiusMd,
        ),
        child: AspectRatio(
          aspectRatio: aspect,
          child: ItemImage(item: item, width: width),
        ),
      ),
    );
  }
}

/// Which of the header's text: the [top] (name and facts) above the
/// actions, or the [rest] below them.
enum _Part { top, rest }

/// The series (a link), the name, the artist, the facts, the technical
/// badges, "Watched", and the overview.
class _HeaderText extends StatelessWidget {
  const _HeaderText({
    required this.item,
    required this.part,
    this.wide = false,
  });

  final BaseItemDto item;
  final _Part part;

  /// Beside the large poster: a larger name, and the genres under the
  /// facts (on a phone they go with the details).
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final facts = itemFacts(item, context.l10n);
    final badges = technicalBadges(item);
    final top = part == _Part.top;
    final rest = part == _Part.rest;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (top) ...[
          if ((item.seriesId, item.seriesName) case (
            final String seriesId,
            final String seriesName,
          ))
            TextButton(
              key: ItemScreen.seriesLink,
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () => context.push(Routes.item(seriesId)),
              child: Text(seriesName, style: theme.textTheme.titleMedium),
            ).withFocusRing(context),
          Text(
            item.name,
            key: ItemScreen.title,
            // Beside the poster on a phone: a size that fits the column.
            style: wide
                ? theme.textTheme.headlineLarge
                : theme.textTheme.headlineSmall,
          ),
          if (item.albumArtist case final String artist)
            Text(artist, style: theme.textTheme.titleMedium),
          if (facts.isNotEmpty || item.communityRating != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(
                spacing: 12,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (item.communityRating case final double rating
                      when rating > 0)
                    _Rating(rating),
                  if (facts.isNotEmpty)
                    Text(
                      facts,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          if (item.genres.isNotEmpty && wide)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                item.genres.join(' · '),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
        if (rest && badges.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Wrap(
              spacing: context.tokens.space(1),
              runSpacing: context.tokens.space(1),
              children: [for (final b in badges) MediaBadge(b)],
            ),
          ),
        if (rest && (item.userData?.played ?? false))
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                const Icon(Icons.check_circle_outline, size: 18),
                const SizedBox(width: 6),
                Text(context.l10n.watched),
              ],
            ),
          ),
        if (item.taglines.firstOrNull case final String tagline
            when rest && tagline.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(
              tagline,
              style: theme.textTheme.titleMedium?.copyWith(
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        if (item.overview case final String overview
            when rest && overview.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(overview, style: theme.textTheme.bodyLarge),
          ),
        if (rest) _Details(item: item, genres: !wide),
      ],
    );
  }
}

/// A star and the community rating (8.6), out of 10.
class _Rating extends StatelessWidget {
  const _Rating(this.rating);

  final double rating;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = rating.toStringAsFixed(1);
    final label = context.l10n.communityRating(text);
    return Tooltip(
      message: label,
      child: Semantics(
        label: label,
        excludeSemantics: true,
        child: Row(
          key: ItemHeader.rating,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.star_rounded,
              size: 18,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 4),
            Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Label and value lines: genres (on a phone, where they are not beside
/// the poster), studio, director, writers; whichever are known.
class _Details extends StatelessWidget {
  const _Details({required this.item, required this.genres});

  final BaseItemDto item;
  final bool genres;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lines = [
      if (genres && item.genres.isNotEmpty) (l10n.genres, item.genres),
      if (item.studios.isNotEmpty)
        (l10n.studios, [for (final s in item.studios) s.name]),
      if (peopleOf(item, 'Director') case final d when d.isNotEmpty)
        (l10n.directors, d),
      if (peopleOf(item, 'Writer') case final w when w.isNotEmpty)
        (l10n.writers, w),
    ];
    if (lines.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final label = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Padding(
      key: ItemHeader.details,
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (name, values) in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: '$name  ', style: label),
                    // At most a few names: a long crew list says nothing.
                    TextSpan(text: values.take(4).join(', ')),
                  ],
                ),
                style: theme.textTheme.bodyMedium,
              ),
            ),
        ],
      ),
    );
  }
}

/// The [ItemHeader] while the item loads, laid out as it will be: the
/// poster beside the name and the facts, where the buttons go, then a few
/// lines of overview.
class ItemHeaderSkeleton extends StatelessWidget {
  const ItemHeaderSkeleton({super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final text = Theme.of(context).textTheme;
      final radius = context.tokens.radiusSm;
      final wide =
          WindowSize.ofWidth(constraints.maxWidth).atLeast(WindowSize.medium) &&
          !WindowSize.isShort(context);
      final posterWidth = wide
          ? 240.0
          : math.min(
              WindowSize.isShort(context)
                  ? ItemHeader.shortPosterWidth
                  : ItemHeader.compactPosterWidth,
              constraints.maxWidth / 3,
            );
      Widget overview() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final f in const [1.0, 1.0, 0.94, 0.6])
            FractionallySizedBox(
              widthFactor: f,
              child: Bone.text(context, text.bodyLarge),
            ),
        ],
      );
      // Where the actions go.
      final button = Bone(
        width: 140,
        height: 40,
        radius: context.tokens.radiusMd,
      );
      final name = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Bone.text(
            context,
            wide ? text.headlineLarge : text.headlineSmall,
            width: math.min(360, constraints.maxWidth * 0.5),
          ),
          const SizedBox(height: 8),
          Bone.text(context, text.bodyMedium, width: 160),
          if (wide) ...[
            const SizedBox(height: 24),
            button,
            const SizedBox(height: 16),
            overview(),
          ],
        ],
      );
      return Skeleton(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Bone(
                  width: posterWidth,
                  height: posterWidth * 3 / 2,
                  radius: radius,
                ),
                SizedBox(width: wide ? 32 : 16),
                Expanded(child: name),
              ],
            ),
            if (!wide) ...[
              const SizedBox(height: 20),
              button,
              const SizedBox(height: 16),
              overview(),
            ],
          ],
        ),
      );
    },
  );
}
