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
/// The episode in the slot plays on a tap or Enter (the one already playing
/// just closes the panel).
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

  /// An episode: its picture (progress, watched), number and name, length.
  Widget _row(
    BuildContext context,
    BaseItemDto episode,
    double near,
    bool compact,
    VoidCallback onTap,
  ) {
    final tokens = context.tokens;
    final progress = (episode.userData?.playedPercentage ?? 0) / 100;
    final watched = episode.userData?.played ?? false;
    final isPlaying = episode.id == playing.id;
    final number = episode.indexNumber;
    return PanelWheelRow(
      itemKey: PlayerScreen.panelEpisode(episode.id),
      title: number == null ? episode.name : '$number. ${episode.name}',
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
      onTap: onTap,
      picture: Stack(
        fit: StackFit.expand,
        children: [
          ItemImage(item: episode, width: 128),
          if (progress > 0 && !isPlaying)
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
                  size: 18,
                  color: tokens.osdAccent,
                ),
              ),
            ),
        ],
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
