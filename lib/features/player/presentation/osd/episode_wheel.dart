import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../api/models/base_item_dto.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/ticks.dart';
import '../../../../l10n/l10n.dart';
import '../../../library/presentation/item_card.dart';
import '../player_screen.dart';
import 'control_button.dart';
import 'panel_wheel.dart';

/// The series' episodes on a [PanelWheel], through every season in order,
/// the one playing in the slot when it opens. Above it, the slot's season,
/// "Episode N of M" and jumps to the season before or after.
///
/// The episode in the slot shows its details ([_SlotCard]) and plays on a
/// tap or Enter, from where it was left (the one already playing just
/// closes the panel).
class EpisodeWheel extends StatelessWidget {
  const EpisodeWheel({
    super.key,
    required this.episodes,
    required this.playing,
    required this.onPlay,
    required this.onClose,
  });

  /// In the series' order.
  final List<BaseItemDto> episodes;
  final BaseItemDto playing;
  final void Function(BaseItemDto episode) onPlay;
  final VoidCallback onClose;

  /// The first episode of the season before or after episode [at]'s.
  int? _seasonStart(int at, int direction) {
    final season = _seasonOf(episodes[at]);
    if (direction < 0) {
      // Back to where its season starts, then one more season.
      var i = at;
      while (i > 0 && _seasonOf(episodes[i - 1]) == season) {
        i--;
      }
      if (i == 0) return null;
      final before = _seasonOf(episodes[i - 1]);
      while (i > 0 && _seasonOf(episodes[i - 1]) == before) {
        i--;
      }
      return i;
    }
    for (var i = at + 1; i < episodes.length; i++) {
      if (_seasonOf(episodes[i]) != season) return i;
    }
    return null;
  }

  /// Seasons by id; episodes without one by their number.
  static String _seasonOf(BaseItemDto e) =>
      e.seasonId ?? 'number:${e.parentIndexNumber}';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PanelWheel(
      count: episodes.length,
      initial: math.max(0, episodes.indexWhere((e) => e.id == playing.id)),
      previousLabel: l10n.panelPreviousEpisode,
      nextLabel: l10n.panelNextEpisode,
      onPick: (i) =>
          episodes[i].id == playing.id ? onClose() : onPlay(episodes[i]),
      header: _header,
      // Rows a little apart, so some show around the taller slot.
      extents: (context, {required compact}) => (
        pitch: compact ? 60 : 64,
        slot: _SlotCard.heightOf(context, compact: compact),
      ),
      row: (context, i, {required near, required compact, required onTap}) =>
          _row(context, episodes[i], near, compact, onTap),
    );
  }

  Widget _header(BuildContext context, int at, void Function(int) go) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final current = episodes[at];
    final season = [
      for (final e in episodes)
        if (_seasonOf(e) == _seasonOf(current)) e,
    ];
    final previous = _seasonStart(at, -1);
    final next = _seasonStart(at, 1);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                seasonName(context, current),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: tokens.osdInk,
                ),
              ),
              Text(
                l10n.episodeOfTotal(season.indexOf(current) + 1, season.length),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.osdInkMuted,
                ),
              ),
            ],
          ),
        ),
        ControlButton.material(
          key: PlayerScreen.panelPreviousSeason,
          material: Icons.chevron_left,
          label: l10n.previousSeason,
          onPressed: previous == null ? null : () => go(previous),
        ),
        ControlButton.material(
          key: PlayerScreen.panelNextSeason,
          material: Icons.chevron_right,
          label: l10n.nextSeason,
          onPressed: next == null ? null : () => go(next),
        ),
      ],
    );
  }

  /// An episode: off the slot, a row (its picture, number and name,
  /// length); in it, or nearly, a card with its details ([_SlotCard]).
  Widget _row(
    BuildContext context,
    BaseItemDto episode,
    double near,
    bool compact,
    VoidCallback onTap,
  ) {
    final isPlaying = episode.id == playing.id;
    if (near >= 0.5) {
      return _SlotCard(
        episode: episode,
        playing: isPlaying,
        compact: compact,
        onTap: onTap,
      );
    }
    return PanelWheelRow(
      itemKey: PlayerScreen.panelEpisode(episode.id),
      title: _title(episode),
      detail: switch (episode.runTimeTicks) {
        final int ticks when ticks > 0 => formatRuntime(
          ticksToDuration(ticks),
          context.l10n,
        ),
        _ => null,
      },
      playing: isPlaying,
      near: near,
      compact: compact,
      small: true,
      onTap: onTap,
      picture: _EpisodePicture(episode: episode, playing: isPlaying),
    );
  }
}

/// "3. Its name": how the panel names an episode, in a row or the card.
String _title(BaseItemDto episode) => switch (episode.indexNumber) {
  final int number => '$number. ${episode.name}',
  null => episode.name,
};

/// An episode's picture in the panel: how much of it was watched, and
/// whether it all was.
class _EpisodePicture extends StatelessWidget {
  const _EpisodePicture({
    required this.episode,
    required this.playing,
    this.check = 18,
  });

  final BaseItemDto episode;
  final bool playing;

  /// The watched mark's size.
  final double check;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final progress = (episode.userData?.playedPercentage ?? 0) / 100;
    final watched = episode.userData?.played ?? false;
    return Stack(
      fit: StackFit.expand,
      children: [
        ItemImage(item: episode, width: _SlotCard.thumbWidth),
        if (progress > 0 && !playing)
          Align(
            alignment: Alignment.bottomCenter,
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 3,
              color: tokens.osdAccent,
              backgroundColor: tokens.osdTrack,
            ),
          ),
        if (watched)
          Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(
                Icons.check_circle,
                key: PlayerScreen.panelWatched(episode.id),
                size: check,
                color: tokens.osdAccent,
              ),
            ),
          ),
      ],
    );
  }
}

/// The episode in the wheel's slot, with what there is to know before
/// playing it: its number, length, year and ratings, whether it was
/// watched (or how much is left), its name and overview, and what a tap
/// does (play, resume, play again, or back to the one playing). In a short
/// panel, only what fits: no overview, no button.
///
/// Always [heightOf] tall, whatever the episode, so the wheel knows where
/// its rows go; while it rolls in or out it is clipped to the room it has.
class _SlotCard extends StatelessWidget {
  const _SlotCard({
    required this.episode,
    required this.playing,
    required this.compact,
    required this.onTap,
  });

  final BaseItemDto episode;
  final bool playing;
  final bool compact;
  final VoidCallback onTap;

  /// Its picture's width (the rows' are smaller).
  static const thumbWidth = 144.0;
  static const _compactThumbWidth = 112.0;
  static const _pad = 8.0;
  static const _buttonHeight = AppTokens.buttonSmall;
  static const _overviewLines = 3;

  static double _thumbWidth(bool compact) =>
      compact ? _compactThumbWidth : thumbWidth;

  /// How tall it is: the picture or the facts beside it (whichever is
  /// taller), the title, and in a tall panel the overview and the button;
  /// lines measured in the user's text size.
  static double heightOf(BuildContext context, {required bool compact}) {
    final text = Theme.of(context).textTheme;
    final scaler = MediaQuery.textScalerOf(context);
    double line(TextStyle? style) =>
        scaler.scale(style?.fontSize ?? 14) * (style?.height ?? 1.3);
    final facts =
        line(text.labelSmall) +
        4 +
        line(text.bodySmall) * (compact ? 2 : 3) +
        (compact ? 2 : 4);
    final top = math.max(_thumbWidth(compact) * 9 / 16, facts);
    final title = line(text.titleSmall) * (compact ? 1 : 2);
    final more = compact
        ? 0
        : 4 + line(text.bodySmall) * _overviewLines + 10 + _buttonHeight;
    // A pixel or two of slack for rounding.
    return (2 * _pad + top + 8 + title + more + 2).ceilToDouble();
  }

  @override
  Widget build(BuildContext context) {
    final height = heightOf(context, compact: compact);
    return ClipRect(
      child: OverflowBox(
        minHeight: height,
        maxHeight: height,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: PlayerScreen.panelEpisode(episode.id),
            // The wheel holds the focus and the keys.
            canRequestFocus: false,
            borderRadius: BorderRadius.circular(context.tokens.radiusMd),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(_pad),
              child: _content(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: tokens.osdInkMuted,
    );
    final length = switch (episode.runTimeTicks) {
      final int ticks when ticks > 0 => ticksToDuration(ticks),
      _ => null,
    };
    final watched = episode.userData?.played ?? false;
    final position = resumePosition(episode);
    final resumable = !playing && position > Duration.zero;
    final facts = [
      if (length != null) formatRuntime(length, l10n),
      if (episode.productionYear case final int year) '$year',
    ].join(' · ');
    final String? status;
    if (playing) {
      status = l10n.playingNow;
    } else if (resumable && length != null && length > position) {
      status = l10n.timeLeft(formatRuntime(length - position, l10n));
    } else if (watched) {
      status = l10n.watched;
    } else {
      status = null;
    }
    final action = playing
        ? l10n.panelBackToVideo
        : resumable
        ? l10n.resume
        : watched
        ? l10n.watchAgain
        : l10n.play;
    final thumb = _thumbWidth(compact);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(tokens.radiusSm),
              child: SizedBox(
                width: thumb,
                height: thumb * 9 / 16,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _EpisodePicture(
                      episode: episode,
                      playing: playing,
                      check: 20,
                    ),
                    if (playing)
                      ColoredBox(
                        color: Colors.black.withValues(alpha: 0.45),
                        child: Icon(
                          Icons.equalizer,
                          color: tokens.osdInk,
                          size: 28,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SizedBox(width: tokens.space(3)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (episodeNumber(episode, l10n) case final String number)
                    Text(
                      number.toUpperCase(),
                      maxLines: 1,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: tokens.osdInkMuted,
                      ),
                    ),
                  const SizedBox(height: 4),
                  if (facts.isNotEmpty)
                    Text(
                      facts,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: muted,
                    ),
                  if (!compact) _ratings(context, muted),
                  if (status != null)
                    Text(
                      status,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: muted?.copyWith(
                        color: playing ? tokens.osdAccent : null,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          _title(episode),
          maxLines: compact ? 1 : 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(color: tokens.osdInk),
        ),
        if (!compact) ...[
          const SizedBox(height: 4),
          if (episode.overview case final String overview
              when overview.isNotEmpty)
            Text(
              overview,
              maxLines: _overviewLines,
              overflow: TextOverflow.ellipsis,
              style: muted,
            ),
          const Spacer(),
          Align(
            alignment: Alignment.centerLeft,
            child: _button(context, action),
          ),
        ],
      ],
    );
  }

  /// The community rating (a star) and the official one, when known.
  Widget _ratings(BuildContext context, TextStyle? muted) {
    final tokens = context.tokens;
    final community = switch (episode.communityRating) {
      final double r when r > 0 => r,
      _ => null,
    };
    final official = episode.officialRating;
    if (community == null && official == null) return const SizedBox.shrink();
    return Row(
      children: [
        if (community != null) ...[
          Icon(Icons.star_rounded, size: 14, color: tokens.osdAccent),
          const SizedBox(width: 2),
          Text(
            community.toStringAsFixed(1),
            semanticsLabel: context.l10n.communityRating(
              community.toStringAsFixed(1),
            ),
            style: muted,
          ),
          if (official != null) const SizedBox(width: 8),
        ],
        if (official != null)
          Flexible(
            child: Text(
              official,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: muted,
            ),
          ),
      ],
    );
  }

  /// What a tap on the card does, shaped as a button (the whole card takes
  /// the tap, and the wheel the keys).
  Widget _button(BuildContext context, String label) {
    final tokens = context.tokens;
    final style = Theme.of(context).textTheme.labelLarge;
    final ink = playing ? tokens.osdInk : tokens.onPrimaryButton;
    return ExcludeSemantics(
      child: Container(
        height: _buttonHeight,
        padding: EdgeInsets.only(left: tokens.space(3), right: tokens.space(4)),
        decoration: BoxDecoration(
          color: playing ? tokens.osdHover : tokens.primaryButton,
          borderRadius: BorderRadius.circular(tokens.radiusMd),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.play_arrow, size: 20, color: ink),
            SizedBox(width: tokens.space(1)),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style?.copyWith(color: ink, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Season 2", or the season's own name.
String seasonName(BuildContext context, BaseItemDto episode) =>
    episode.seasonName ??
    switch (episode.parentIndexNumber) {
      final int n => context.l10n.seasonNumber(n),
      null => context.l10n.seasons,
    };
