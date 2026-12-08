import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../api/models/base_item_dto.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/ticks.dart';
import '../../../../l10n/l10n.dart';
import '../../../../widgets/focus_ring.dart';
import '../../../../widgets/player_glyph.dart';
import '../../../library/presentation/item_card.dart';
import '../../application/play_queue.dart';
import '../../application/trickplay.dart';
import '../../data/playback_repository.dart';
import '../../data/player_engine.dart';
import '../player_screen.dart';
import 'seek_bar.dart';

/// A while after pausing, over the dimmed picture: what is playing (its
/// series, name, number, year, length, how much is left and the
/// overview) and what comes next, a click away: on an episode the ones
/// after it, on a movie with chapter marks its next chapters. The controls
/// hide over it and come back with the mouse; playing again takes it away.
class PauseScreen extends StatelessWidget {
  const PauseScreen({
    super.key,
    required this.item,
    required this.engine,
    required this.bottomRoom,
    required this.onPlay,
    this.chapters = const [],
    this.mediaSourceId,
    this.onSeek,
    this.onAll,
  });

  /// How long the video stays paused before it shows.
  static const after = Duration(seconds: 5);

  /// The coming episodes or chapters shown, at most.
  static const comingCount = 3;

  static const cardWidth = 176.0;

  final BaseItemDto item;
  final PlayerEngine engine;

  /// Kept clear at the bottom, for the controls when they come back.
  final double bottomRoom;
  final void Function(BaseItemDto episode) onPlay;

  /// A movie's chapter marks (two or more for a row), the stream their
  /// pictures come from, and what picking one does.
  final List<SeekChapter> chapters;
  final String? mediaSourceId;
  final void Function(Duration start)? onSeek;

  /// Opens the side panel with every episode or chapter (null: no link).
  final VoidCallback? onAll;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final episode = item.type == BaseItemKind.episode && item.seriesId != null;
    final Widget? coming = episode
        ? _ComingEpisodes(playing: item, onPlay: onPlay, onAll: onAll)
        : switch ((onSeek, mediaSourceId)) {
            (final onSeek?, final sourceId?) when chapters.length > 1 =>
              _ComingChapters(
                item: item,
                mediaSourceId: sourceId,
                engine: engine,
                chapters: chapters,
                onSeek: onSeek,
                onAll: onAll,
              ),
            _ => null,
          };
    return Stack(
      key: PlayerScreen.pauseScreen,
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  tokens.osdScrim,
                  tokens.osdScrim.withValues(alpha: tokens.osdScrim.a * 0.7),
                  tokens.osdScrim.withValues(alpha: tokens.osdScrim.a * 0.3),
                ],
                stops: const [0, 0.45, 1],
              ),
            ),
          ),
        ),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              final side = (box.maxWidth * 0.07).clamp(
                tokens.space(4),
                tokens.space(16),
              );
              // Short windows (a phone on its side) keep to the title. A
              // TV's (540 high, less its overscan) has room for what comes
              // next, closer to the top, but not for the overview.
              final room = box.maxHeight - bottomRoom;
              final roomy = room > 420;
              final offers = room > 300;
              return Padding(
                padding: EdgeInsets.fromLTRB(
                  side,
                  tokens.space(!roomy && offers ? 4 : 16),
                  side,
                  bottomRoom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: SingleChildScrollView(
                          child: _About(
                            item: item,
                            engine: engine,
                            overview: roomy,
                          ),
                        ),
                      ),
                    ),
                    if (coming != null && offers) coming,
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// "PAUSED", the series, the name, a line of facts and the overview.
class _About extends StatelessWidget {
  const _About({
    required this.item,
    required this.engine,
    required this.overview,
  });

  final BaseItemDto item;
  final PlayerEngine engine;
  final bool overview;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    final l10n = context.l10n;
    final muted = text.bodyLarge?.copyWith(color: tokens.osdInkMuted);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.pausedLabel.toUpperCase(),
            style: text.labelSmall?.copyWith(
              color: tokens.osdInkMuted,
              letterSpacing: 1,
            ),
          ),
          SizedBox(height: tokens.space(2)),
          if (item.seriesName case final String series
              when item.type == BaseItemKind.episode)
            Text(
              series,
              style: text.titleMedium?.copyWith(color: tokens.osdInkMuted),
            ),
          Text(
            item.name,
            style: text.headlineLarge?.copyWith(
              color: tokens.osdInk,
              fontSize: 36,
              height: 1.15,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: tokens.space(2)),
          StreamBuilder<Duration>(
            stream: engine.positionStream,
            initialData: engine.position,
            builder: (context, snap) {
              final length = engine.duration;
              final left = length - (snap.data ?? Duration.zero);
              return Text(
                [
                  ?episodeNumber(item, l10n),
                  if (item.productionYear case final int year) '$year',
                  if (length > Duration.zero) formatRuntime(length, l10n),
                  if (left > const Duration(minutes: 1))
                    l10n.timeLeft(formatRuntime(left, l10n)),
                ].join('  ·  '),
                style: muted,
              );
            },
          ),
          if (item.overview case final String about
              when overview && about.isNotEmpty) ...[
            SizedBox(height: tokens.space(3)),
            Text(
              about,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: muted?.copyWith(height: 1.5),
            ),
          ],
        ],
      ),
    );
  }
}

/// The episodes after [playing] in its series (on into the next season).
class _ComingEpisodes extends ConsumerWidget {
  const _ComingEpisodes({
    required this.playing,
    required this.onPlay,
    required this.onAll,
  });

  final BaseItemDto playing;
  final void Function(BaseItemDto episode) onPlay;
  final VoidCallback? onAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final episodes =
        ref.watch(seriesEpisodesProvider(playing.seriesId!)).value ??
        const <BaseItemDto>[];
    final at = episodes.indexWhere((e) => e.id == playing.id);
    // The last episode, or the list not there yet: nothing to offer.
    if (at < 0 || at + 1 >= episodes.length) return const SizedBox.shrink();
    return _ComingRow(
      allLabel: l10n.allEpisodes,
      onAll: onAll,
      cards: [
        for (final (i, e)
            in episodes.skip(at + 1).take(PauseScreen.comingCount).indexed)
          _ComingCard(
            itemKey: PlayerScreen.pauseEpisode(e.id),
            picture: ItemImage(item: e, width: PauseScreen.cardWidth),
            badge: switch (e.runTimeTicks) {
              final int ticks when ticks > 0 => formatRuntime(
                ticksToDuration(ticks),
                l10n,
              ),
              _ => null,
            },
            label: switch (episodeNumber(e, l10n) ?? '') {
              final n when i == 0 => l10n.nextEpisodeNumber(n),
              final n => n,
            },
            first: i == 0,
            name: e.name,
            onTap: () => onPlay(e),
          ),
      ],
    );
  }
}

/// A movie's chapters after where it is paused, each with the picture of
/// its first moment (the trickplay one, when the server made them).
class _ComingChapters extends ConsumerStatefulWidget {
  const _ComingChapters({
    required this.item,
    required this.mediaSourceId,
    required this.engine,
    required this.chapters,
    required this.onSeek,
    required this.onAll,
  });

  final BaseItemDto item;
  final String mediaSourceId;
  final PlayerEngine engine;
  final List<SeekChapter> chapters;
  final void Function(Duration start) onSeek;
  final VoidCallback? onAll;

  @override
  ConsumerState<_ComingChapters> createState() => _ComingChaptersState();
}

class _ComingChaptersState extends ConsumerState<_ComingChapters> {
  /// Its own: the seek bar's keeps few tiles. Made at the start, not when
  /// first used: dispose cannot read providers.
  late final TrickplayThumbnails? _thumbnails;
  final _stills = <int, ui.Image>{};
  final _asked = <int>{};

  @override
  void initState() {
    super.initState();
    _thumbnails = TrickplayThumbnails.of(
      widget.item,
      widget.mediaSourceId,
      ref.read(playbackRepositoryProvider),
    );
  }

  @override
  void dispose() {
    for (final still in _stills.values) {
      still.dispose();
    }
    _thumbnails?.dispose();
    super.dispose();
  }

  /// The picture of chapter [i], once: it shows when it comes.
  void _ask(int i) {
    final thumbnails = _thumbnails;
    if (thumbnails == null || !_asked.add(i)) return;
    unawaited(
      thumbnails.still(widget.chapters[i].start).then((still) {
        if (!mounted) return still?.dispose();
        if (still != null) setState(() => _stills[i] = still);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = context.l10n;
    final engine = widget.engine;
    // Paused, but it may still be moved with the keys.
    return StreamBuilder<Duration>(
      stream: engine.positionStream,
      initialData: engine.position,
      builder: (context, snap) {
        final position = snap.data ?? engine.position;
        final coming = [
          for (final (i, c) in widget.chapters.indexed)
            if (c.start > position) (index: i, chapter: c),
        ].take(PauseScreen.comingCount).toList();
        if (coming.isEmpty) return const SizedBox.shrink();
        return _ComingRow(
          allLabel: l10n.allChapters,
          onAll: widget.onAll,
          cards: [
            for (final (n, (:index, :chapter)) in coming.indexed)
              _ComingCard(
                itemKey: PlayerScreen.pauseChapter(index),
                picture: switch (_stills[index]) {
                  final ui.Image still => RawImage(
                    image: still,
                    fit: BoxFit.cover,
                  ),
                  null => Builder(
                    builder: (_) {
                      _ask(index);
                      return ColoredBox(
                        color: tokens.osdSurface,
                        child: Center(
                          child: GlyphIcon(
                            PlayerGlyph.chapters,
                            color: tokens.osdInkMuted,
                          ),
                        ),
                      );
                    },
                  ),
                },
                label: n == 0
                    ? l10n.nextEpisodeNumber(formatPosition(chapter.start))
                    : formatPosition(chapter.start),
                first: n == 0,
                name: switch (chapter.name) {
                  final String name when name.isNotEmpty => name,
                  _ => l10n.chapterNumber(index + 1),
                },
                onTap: () => widget.onSeek(chapter.start),
              ),
          ],
        );
      },
    );
  }
}

/// "UP NEXT", the link to all of them, and the cards in a row that
/// scrolls sideways when the window is narrow.
class _ComingRow extends StatelessWidget {
  const _ComingRow({
    required this.allLabel,
    required this.onAll,
    required this.cards,
  });

  final String allLabel;
  final VoidCallback? onAll;
  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: tokens.space(4)),
        Row(
          children: [
            Text(
              context.l10n.comingUp.toUpperCase(),
              style: text.labelSmall?.copyWith(
                color: tokens.osdInkMuted,
                letterSpacing: 1,
              ),
            ),
            if (onAll case final VoidCallback all) ...[
              SizedBox(width: tokens.space(3)),
              TextButton(
                key: PlayerScreen.pauseAll,
                onPressed: all,
                style: TextButton.styleFrom(foregroundColor: tokens.osdInk),
                child: Text(allLabel),
              ).withFocusRing(context, color: tokens.osdAccent),
            ],
          ],
        ),
        SizedBox(height: tokens.space(2)),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final card in cards)
                Padding(
                  padding: EdgeInsets.only(right: tokens.space(3)),
                  child: card,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// What comes next, as a card: its picture ([badge] on it), a [label]
/// (the [first] one in the accent) and its name.
class _ComingCard extends StatefulWidget {
  const _ComingCard({
    required this.itemKey,
    required this.picture,
    required this.label,
    required this.first,
    required this.name,
    required this.onTap,
    this.badge,
  });

  final Key itemKey;
  final Widget picture;
  final String? badge;
  final String label;
  final bool first;
  final String name;
  final VoidCallback onTap;

  @override
  State<_ComingCard> createState() => _ComingCardState();
}

class _ComingCardState extends State<_ComingCard> {
  bool _lit = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(tokens.radiusMd);
    return SizedBox(
      width: PauseScreen.cardWidth,
      child: InkWell(
        key: widget.itemKey,
        onTap: widget.onTap,
        onHover: (on) => setState(() => _lit = on),
        onFocusChange: (on) => setState(() => _lit = on),
        borderRadius: radius,
        hoverColor: Colors.transparent,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        focusColor: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                  color: _lit ? tokens.osdInk : Colors.transparent,
                  width: 2,
                ),
              ),
              child: ClipRRect(
                borderRadius: radius,
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      widget.picture,
                      if (widget.badge case final String badge)
                        Positioned(
                          right: tokens.space(1),
                          bottom: tokens.space(1),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: tokens.osdScrim,
                              borderRadius: BorderRadius.circular(
                                tokens.radiusSm,
                              ),
                            ),
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: tokens.space(1),
                              ),
                              child: Text(
                                badge,
                                style: text.labelSmall?.copyWith(
                                  color: tokens.osdInk,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(height: tokens.space(2)),
            Text(
              widget.label,
              style: text.labelMedium?.copyWith(
                color: widget.first ? tokens.osdAccent : tokens.osdInkMuted,
              ),
            ),
            Text(
              widget.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodyMedium?.copyWith(color: tokens.osdInk),
            ),
          ],
        ),
      ),
    );
  }
}
