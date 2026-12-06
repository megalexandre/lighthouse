import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../api/models/base_item_dto.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/ticks.dart';
import '../../../../core/touch.dart';
import '../../../../l10n/l10n.dart';
import '../../../library/presentation/item_card.dart';
import '../player_screen.dart';
import 'control_button.dart';

/// The series' episodes as a wheel, a roulette: one episode at a time in the
/// slot in the middle, highlighted (larger, a play button); the others above
/// and below, smaller, fainter and tilted away. It runs through every season,
/// in order. Whatever moves it (the mouse wheel, a drag, the arrows, a tap on
/// another episode) rolls it by whole episodes: it always comes to rest with
/// one in the slot.
///
/// The episode in the slot plays on a tap or Enter (the one already playing
/// just closes the panel).
class EpisodeWheel extends StatefulWidget {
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

  /// How long one roll takes, whatever its length.
  static const roll = Duration(milliseconds: 380);

  @override
  State<EpisodeWheel> createState() => _EpisodeWheelState();
}

class _EpisodeWheelState extends State<EpisodeWheel>
    with SingleTickerProviderStateMixin {
  /// How far each step leans away from the viewer, in radians (about 14°).
  static const _tilt = 0.24;

  /// Episodes drawn on each side of the slot; further ones are not built.
  static const _reach = 4;

  /// The episode the wheel is going to, or at: the one in the slot.
  late int _target = math.max(
    0,
    widget.episodes.indexWhere((e) => e.id == widget.playing.id),
  );

  /// Where the wheel is, in episodes: whole at rest, between two while it
  /// rolls or follows a finger.
  late final _wheel = AnimationController.unbounded(
    vsync: this,
    value: _target.toDouble(),
  );

  final _focus = FocusNode(debugLabel: 'episode wheel');
  bool _focused = false;

  /// Where a drag started, in episodes.
  double? _dragFrom;

  @override
  void dispose() {
    _wheel.dispose();
    _focus.dispose();
    super.dispose();
  }

  int get _last => widget.episodes.length - 1;

  /// Rolls to episode [to] (kept within the list).
  void _go(int to) {
    final target = to.clamp(0, _last);
    setState(() => _target = target);
    if (MediaQuery.disableAnimationsOf(context)) {
      _wheel.value = target.toDouble();
    } else {
      unawaited(
        _wheel.animateTo(
          target.toDouble(),
          duration: EpisodeWheel.roll,
          curve: Curves.easeOutCubic,
        ),
      );
    }
  }

  /// A tap on episode [i], or Enter on the slot's.
  void _pick(int i) {
    if (i != _target) return _go(i);
    final episode = widget.episodes[i];
    if (episode.id == widget.playing.id) return widget.onClose();
    widget.onPlay(episode);
  }

  /// One step a turn of the mouse wheel, whatever its size: a fast spin
  /// rolls many, and it never stops between two. Claimed, so it does not
  /// also reach the player (where the wheel is the volume).
  void _onSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || event.scrollDelta.dy == 0) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      _go(_target + event.scrollDelta.dy.sign.toInt());
    });
  }

  void _dragStart(DragStartDetails _) {
    _wheel.stop();
    _dragFrom = _wheel.value;
  }

  void _dragUpdate(DragUpdateDetails d, double pitch) {
    // Up to a little past the ends, which it springs back from.
    _wheel.value = (_wheel.value - d.delta.dy / pitch).clamp(-0.4, _last + 0.4);
  }

  /// Lands on a whole episode: where the finger left it, carried a little
  /// further by a flick; a real drag moves at least one.
  void _dragEnd(DragEndDetails d, double pitch) {
    final from = _dragFrom ?? _wheel.value;
    _dragFrom = null;
    final carried = -(d.primaryVelocity ?? 0) / pitch * 0.12;
    var to = (_wheel.value + carried).round();
    final moved = (_wheel.value - from) * pitch;
    if (to == from.round() && moved.abs() > 16) {
      to += moved.sign.toInt();
    }
    _go(to);
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final by = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowUp => -1,
      LogicalKeyboardKey.arrowDown => 1,
      LogicalKeyboardKey.pageUp => -5,
      LogicalKeyboardKey.pageDown => 5,
      _ => null,
    };
    if (by != null) {
      _go(_target + by);
      return KeyEventResult.handled;
    }
    if (event is KeyDownEvent &&
        (event.logicalKey == LogicalKeyboardKey.enter ||
            event.logicalKey == LogicalKeyboardKey.numpadEnter ||
            event.logicalKey == LogicalKeyboardKey.space)) {
      _pick(_target);
      return KeyEventResult.handled;
    }
    // Esc and C close the panel: the player's.
    return KeyEventResult.ignored;
  }

  /// The first episode of the season before or after the slot's.
  int? _seasonStart(int direction) {
    final season = _seasonOf(widget.episodes[_target]);
    if (direction < 0) {
      // Back to where the slot's season starts, then one more season.
      var i = _target;
      while (i > 0 && _seasonOf(widget.episodes[i - 1]) == season) {
        i--;
      }
      if (i == 0) return null;
      final before = _seasonOf(widget.episodes[i - 1]);
      while (i > 0 && _seasonOf(widget.episodes[i - 1]) == before) {
        i--;
      }
      return i;
    }
    for (var i = _target + 1; i <= _last; i++) {
      if (_seasonOf(widget.episodes[i]) != season) return i;
    }
    return null;
  }

  /// Seasons by id; episodes without one by their number.
  static String _seasonOf(BaseItemDto e) =>
      e.seasonId ?? 'number:${e.parentIndexNumber}';

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    if (widget.episodes.isEmpty) return const SizedBox.shrink();
    final current = widget.episodes[_target];
    final season = [
      for (final e in widget.episodes)
        if (_seasonOf(e) == _seasonOf(current)) e,
    ];
    final previous = _seasonStart(-1);
    final next = _seasonStart(1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            tokens.space(4),
            0,
            tokens.space(1),
            tokens.space(1),
          ),
          child: Row(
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
                      l10n.episodeOfTotal(
                        season.indexOf(current) + 1,
                        season.length,
                      ),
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
                onPressed: previous == null ? null : () => _go(previous),
              ),
              ControlButton.material(
                key: PlayerScreen.panelNextSeason,
                material: Icons.chevron_right,
                label: l10n.nextSeason,
                onPressed: next == null ? null : () => _go(next),
              ),
            ],
          ),
        ),
        Expanded(child: _wheelArea(context)),
        // A finger drags the wheel; a mouse also has these.
        if (!isTouch(context))
          Padding(
            padding: EdgeInsets.only(bottom: tokens.space(1)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ControlButton.material(
                  key: PlayerScreen.panelPreviousEpisode,
                  material: Icons.keyboard_arrow_up,
                  label: l10n.panelPreviousEpisode,
                  shortcut: '↑',
                  onPressed: _target > 0 ? () => _go(_target - 1) : null,
                ),
                SizedBox(width: tokens.space(4)),
                ControlButton.material(
                  key: PlayerScreen.panelNextEpisode,
                  material: Icons.keyboard_arrow_down,
                  label: l10n.panelNextEpisode,
                  shortcut: '↓',
                  onPressed: _target < _last ? () => _go(_target + 1) : null,
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _wheelArea(BuildContext context) {
    final tokens = context.tokens;
    return LayoutBuilder(
      builder: (context, constraints) {
        // A short panel (a phone on its side) gets smaller rows.
        final compact = constraints.maxHeight < 320;
        final pitch = compact ? 76.0 : 96.0;
        final rowHeight = pitch - 8;
        final middle = constraints.maxHeight / 2;
        return Focus(
          key: PlayerScreen.panelWheel,
          focusNode: _focus,
          autofocus: true,
          onKeyEvent: _onKey,
          onFocusChange: (f) => setState(() => _focused = f),
          child: Listener(
            onPointerSignal: _onSignal,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              // Follows the finger from where it touched, not from where
              // the drag was recognised: the rows land where it lifts.
              dragStartBehavior: DragStartBehavior.down,
              onVerticalDragStart: _dragStart,
              onVerticalDragUpdate: (d) => _dragUpdate(d, pitch),
              onVerticalDragEnd: (d) => _dragEnd(d, pitch),
              child: ClipRect(
                child: AnimatedBuilder(
                  animation: _wheel,
                  builder: (context, _) {
                    final at = _wheel.value;
                    final shown = [
                      for (
                        var i = math.max(0, (at - _reach).floor());
                        i <= math.min(_last, (at + _reach).ceil());
                        i++
                      )
                        i,
                    ];
                    // The nearest drawn last, over the others.
                    shown.sort(
                      (a, b) => (b - at).abs().compareTo((a - at).abs()),
                    );
                    return Stack(
                      children: [
                        Positioned(
                          key: PlayerScreen.panelSlot,
                          left: tokens.space(2),
                          right: tokens.space(2),
                          top: middle - (rowHeight + 16) / 2,
                          height: rowHeight + 16,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: tokens.osdAccent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(
                                tokens.radiusLg,
                              ),
                              border: Border.all(
                                color: tokens.osdAccent,
                                width: _focused ? 3 : 2,
                              ),
                            ),
                          ),
                        ),
                        for (final i in shown)
                          _placed(
                            context,
                            i,
                            offset: i - at,
                            middle: middle,
                            pitch: pitch,
                            rowHeight: rowHeight,
                            compact: compact,
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Episode [i], [offset] episodes from the slot: further ones smaller,
  /// fainter and leaning away, as on a drum.
  Widget _placed(
    BuildContext context,
    int i, {
    required double offset,
    required double middle,
    required double pitch,
    required double rowHeight,
    required bool compact,
  }) {
    final tokens = context.tokens;
    final far = offset.abs();
    // 1 in the slot, 0 from one step away.
    final near = (1 - far).clamp(0.0, 1.0);
    final scale = far < 1
        ? lerpDouble(0.93, 1.04, near)!
        : math.max(0.7, 1 - 0.07 * far);
    final opacity = far < 1
        ? lerpDouble(0.65, 1, near)!
        : (0.85 - 0.2 * far).clamp(0.0, 1.0);
    return Positioned(
      left: tokens.space(3),
      right: tokens.space(3),
      top: middle + offset * pitch - rowHeight / 2,
      height: rowHeight,
      child: Opacity(
        opacity: opacity,
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..rotateX(-offset * _tilt)
            ..scaleByDouble(scale, scale, 1, 1),
          child: _WheelRow(
            episode: widget.episodes[i],
            playing: widget.episodes[i].id == widget.playing.id,
            near: near,
            compact: compact,
            onTap: () => _pick(i),
          ),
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

/// One episode on the wheel: its picture (progress, watched, the one
/// playing), number and name, length; in the slot ([near] 1), a larger
/// picture and a play button.
class _WheelRow extends StatelessWidget {
  const _WheelRow({
    required this.episode,
    required this.playing,
    required this.near,
    required this.compact,
    required this.onTap,
  });

  final BaseItemDto episode;
  final bool playing;

  /// 1 in the slot, 0 from one step away.
  final double near;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final progress = (episode.userData?.playedPercentage ?? 0) / 100;
    final watched = episode.userData?.played ?? false;
    final number = episode.indexNumber;
    final thumbWidth = compact
        ? lerpDouble(84, 96, near)!
        : lerpDouble(112, 128, near)!;
    final detail = playing
        ? l10n.playingNow
        : switch (episode.runTimeTicks) {
            final int ticks when ticks > 0 => formatRuntime(
              ticksToDuration(ticks),
              l10n,
            ),
            _ => null,
          };
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        key: PlayerScreen.panelEpisode(episode.id),
        // The wheel holds the focus and the keys.
        canRequestFocus: false,
        borderRadius: BorderRadius.circular(tokens.radiusMd),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: tokens.space(2)),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(tokens.radiusSm),
                child: SizedBox(
                  width: thumbWidth,
                  height: thumbWidth * 9 / 16,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ItemImage(item: episode, width: 128),
                      if (playing)
                        ColoredBox(
                          color: Colors.black.withValues(alpha: 0.45),
                          child: Icon(
                            Icons.equalizer,
                            color: tokens.osdInk,
                            size: 24,
                          ),
                        ),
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
                              size: 18,
                              color: tokens.osdAccent,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SizedBox(width: tokens.space(3)),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      number == null
                          ? episode.name
                          : '$number. ${episode.name}',
                      maxLines: compact ? 1 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.osdInk,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (detail != null)
                      Text(
                        detail,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: playing
                              ? tokens.osdAccent
                              : tokens.osdInkMuted,
                        ),
                      ),
                  ],
                ),
              ),
              // The slot's, unless it is the one playing.
              if (near > 0.5 && !playing)
                Padding(
                  padding: EdgeInsets.only(left: tokens.space(2)),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: tokens.osdAccent,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.play_arrow,
                      color: tokens.osdAccentInk,
                      size: 24,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
