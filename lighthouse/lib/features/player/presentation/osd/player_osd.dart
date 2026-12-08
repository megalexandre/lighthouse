import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../api/models/base_item_dto.dart';
import '../../../../api/models/media_stream.dart';
import '../../../../core/input_kind.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/ticks.dart';
import '../../../../core/window_size.dart';
import '../../../../l10n/l10n.dart';
import '../../../../widgets/media_badge.dart';
import '../../../../widgets/player_glyph.dart';
import '../../../library/presentation/item_card.dart';
import '../../application/player_controller.dart';
import '../../application/trickplay.dart';
import '../../data/player_engine.dart';
import '../player_screen.dart';
import 'control_button.dart';
import 'lock.dart';
import 'seek_bar.dart';
import 'settings_menu.dart';
import 'side_panel.dart';
import 'volume_bar.dart';

/// The on-screen controls (the design system's VideoPlayer): the title
/// over a gradient at the top; at the bottom, over another, the seek bar
/// and a row of buttons. Paused, a big play button in the middle.
class PlayerOsd extends StatelessWidget {
  const PlayerOsd({
    super.key,
    required this.session,
    required this.controller,
    required this.chapters,
    required this.thumbnails,
    required this.fullscreen,
    required this.onFullscreen,
    required this.onNext,
    required this.onPrevious,
    required this.onSeekBy,
    required this.onBack,
    required this.onInteract,
    required this.onMenu,
    required this.showCenterPlay,
    this.showTitle = true,
    this.panel,
    this.onPanel,
    this.onFloating,
    this.onLock,
    this.onTurn,
    this.upright = false,
    this.playFocus,
  });

  final PlayerSession session;
  final PlayerController controller;
  final List<SeekChapter> chapters;
  final TrickplayThumbnails? thumbnails;
  final bool fullscreen;

  /// Null: no full-screen button (a TV, always full screen).
  final VoidCallback? onFullscreen;
  final Future<void> Function()? onNext;
  final Future<void> Function() onPrevious;
  final Future<void> Function(Duration) onSeekBy;
  final VoidCallback onBack;
  final VoidCallback onInteract;
  final void Function(SettingsPage page) onMenu;
  final bool showCenterPlay;

  /// False under the pause screen, which names the item itself.
  final bool showTitle;

  /// The side panel this item has, and what opens or closes it; null:
  /// none, and no button.
  final PanelContents? panel;
  final VoidCallback? onPanel;

  /// Into a small window over the others; null: it cannot float (music,
  /// a phone without picture in picture), and no button.
  final VoidCallback? onFloating;

  /// Locks the controls (null: no button).
  final VoidCallback? onLock;

  /// Turns a video between landscape and portrait on a phone (null: no
  /// button); [upright] says which way it is now.
  final VoidCallback? onTurn;
  final bool upright;

  /// The bar's play / pause button's, for the player to give it the focus.
  final FocusNode? playFocus;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final size = WindowSize.of(context);
    final narrow = !size.atLeast(WindowSize.expanded);
    final margin = narrow ? tokens.space(4) : tokens.space(6);
    return Stack(
      fit: StackFit.expand,
      children: [
        Column(
          children: [
            _TitleBar(
              item: session.item,
              margin: margin,
              onBack: onBack,
              showTitle: showTitle,
            ),
            const Spacer(),
            _ControlBar(
              osd: this,
              margin: margin,
              narrow: narrow,
              compact: size == WindowSize.compact,
            ),
          ],
        ),
        if (showCenterPlay)
          _CenterPlay(
            engine: session.engine,
            onSeekBy: onSeekBy,
            onInteract: onInteract,
          ),
        if ((panel, onPanel) case (
          final PanelContents panel,
          final VoidCallback onPanel,
        ))
          _PanelTab(panel: panel, onPressed: onPanel),
      ],
    );
  }
}

/// A tab on the right edge, half way down, that opens the side panel
/// (as Stremio's): the panel's way in where the eye already is, besides
/// its button in the bar.
class _PanelTab extends StatelessWidget {
  const _PanelTab({required this.panel, required this.onPressed});

  final PanelContents panel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    const radius = Radius.circular(48);
    return SafeArea(
      left: false,
      top: false,
      bottom: false,
      child: Align(
        alignment: Alignment.centerRight,
        child: Tooltip(
          message: panel == PanelContents.episodes
              ? context.l10n.episodes
              : context.l10n.chapters,
          child: Material(
            color: tokens.osdSurface,
            borderRadius: const BorderRadius.horizontal(left: radius),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: PlayerScreen.sidePanelTab,
              onTap: onPressed,
              child: SizedBox(
                width: touchTarget,
                height: 96,
                child: Icon(Icons.chevron_left, color: tokens.osdInk),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Do [action], keeping the controls up.
VoidCallback _keepingUp(
  FutureOr<void> Function() action,
  VoidCallback onInteract,
) => () {
  unawaited(Future.sync(action));
  onInteract();
};

/// Top: back and title, over a gradient so they read on any frame. An
/// episode leads with its own name, "Series · S1:E3" under it: the name
/// is what changes from one to the next.
class _TitleBar extends StatelessWidget {
  const _TitleBar({
    required this.item,
    required this.margin,
    required this.onBack,
    required this.showTitle,
  });

  final BaseItemDto item;
  final double margin;
  final VoidCallback onBack;

  /// False under the pause screen, which names the item itself.
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.tokens;
    final (title, subtitle) = switch (item) {
      BaseItemDto(type: BaseItemKind.episode, :final seriesName?) => (
        item.name,
        [seriesName, ?episodeNumber(item, context.l10n)].join(' · '),
      ),
      _ => (item.name, cardSubtitle(item, context.l10n)),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: showTitle ? tokens.scrim(from: Alignment.topCenter) : null,
      ),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            margin - 8,
            tokens.space(3),
            margin,
            tokens.space(8),
          ),
          child: Row(
            children: [
              // A remote's own Back stands for it (as for the other
              // screens' back buttons): the arrows pass it by.
              ExcludeFocus(
                excluding: inputKind(context) == InputKind.remote,
                child: ControlButton(
                  key: PlayerScreen.backButton,
                  icon: PlayerGlyph.back,
                  label: context.l10n.back,
                  shortcut: 'Esc',
                  onPressed: onBack,
                ),
              ),
              SizedBox(width: tokens.space(2)),
              if (showTitle)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        key: PlayerScreen.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: tokens.osdInk,
                        ),
                      ),
                      if (subtitle != null && subtitle.isNotEmpty)
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: tokens.osdInkMuted,
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom: the buttons, and under them, along the bottom edge where a
/// mouse finds it without aiming (as in Jellyfin's web player), the seek
/// bar with the time at its ends (elapsed, what is left). With a mouse the
/// play button leads, bigger, then the rest of the transport, the volume
/// (not on a TV: its remote has it) and when it ends; the quality, the menus and full screen on the right,
/// the padlock last. On touch the padlock leads (as in Jellyfin's Android
/// app) and the transport keeps its symmetric order, play in the middle
/// under the thumb. A phone upright keeps the bar above the buttons: at
/// the bottom edge a drag along it would meet Android's home and back
/// gestures.
class _ControlBar extends StatelessWidget {
  const _ControlBar({
    required this.osd,
    required this.margin,
    required this.narrow,
    required this.compact,
  });

  final PlayerOsd osd;
  final double margin;
  final bool narrow;

  /// A phone upright: the buttons in two rows, the transport on its own.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final engine = osd.session.engine;
    final touch = isTouch(context);
    final lock = osd.onLock;
    // A phone's volume is its keys', a TV's its remote's.
    final volume = inputKind(context) == InputKind.pointer;
    final seekRow = Row(
      children: [
        _Time(engine: engine),
        SizedBox(width: tokens.space(3)),
        Expanded(
          child: SeekBar(
            key: PlayerScreen.seekBar,
            engine: engine,
            chapters: osd.chapters,
            thumbnails: osd.thumbnails,
            onInteract: osd.onInteract,
          ),
        ),
        SizedBox(width: tokens.space(3)),
        _Time(engine: engine, left: true),
      ],
    );
    final buttons = Row(
      children: [
        if (lock != null && touch && !compact) ...[
          LockButton(onPressed: lock),
          SizedBox(width: tokens.space(2)),
        ],
        if (!compact) _Transport(osd: osd, playFirst: !touch),
        if (volume) ...[
          const _Divider(),
          _Volume(
            engine: engine,
            controller: osd.controller,
            onInteract: osd.onInteract,
            slider: !narrow,
          ),
        ],
        // The time takes the room between the groups, so the right-hand
        // buttons end at the bar's end. A Flexible beside a Spacer would
        // split that room in half and leave them partway along.
        if (narrow)
          const Spacer()
        else ...[
          SizedBox(width: tokens.space(3)),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: _EndsAt(engine: engine),
            ),
          ),
        ],
        // No room for the quality badge on a phone.
        _Extras(osd: osd, badges: !compact),
        if (lock != null && !touch) LockButton(onPressed: lock),
      ],
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: tokens.scrim(from: Alignment.bottomCenter),
      ),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            margin,
            tokens.space(12),
            margin,
            // The bar at the bottom has its own room to grab around it.
            compact ? tokens.space(3) : tokens.space(1),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: compact
                ? [
                    seekRow,
                    SizedBox(height: tokens.space(1)),
                    // The bottom row is full: the lock leads the
                    // transport's row instead, the transport centred in
                    // what is left (no room to balance the lock on the
                    // right).
                    Row(
                      children: [
                        if (lock != null) LockButton(onPressed: lock),
                        Expanded(
                          child: Center(child: _Transport(osd: osd)),
                        ),
                      ],
                    ),
                    SizedBox(height: tokens.space(1)),
                    buttons,
                  ]
                : [buttons, seekRow],
          ),
        ),
      ),
    );
  }
}

/// A thin upright line between groups of buttons.
class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) => Container(
    width: 1,
    height: 20,
    margin: EdgeInsets.symmetric(horizontal: context.tokens.space(2)),
    color: context.tokens.osdHover,
  );
}

/// Play / pause, previous, −10 s, +10 s and Next when there is one; on
/// touch ([playFirst] false) play sits in the middle instead.
class _Transport extends StatelessWidget {
  const _Transport({required this.osd, this.playFirst = false});

  final PlayerOsd osd;
  final bool playFirst;

  @override
  Widget build(BuildContext context) {
    final engine = osd.session.engine;
    final tokens = context.tokens;
    VoidCallback tap(FutureOr<void> Function() action) =>
        _keepingUp(action, osd.onInteract);
    final play = StreamBuilder<bool>(
      stream: engine.playingStream,
      initialData: engine.playing,
      builder: (_, snap) {
        final playing = snap.data ?? false;
        return ControlButton(
          key: PlayerScreen.playPauseButton,
          focusNode: osd.playFocus,
          icon: playing ? PlayerGlyph.pause : PlayerGlyph.play,
          label: playing ? context.l10n.pause : context.l10n.play,
          shortcut: context.l10n.keySpace,
          size: 52,
          iconSize: 30,
          onPressed: tap(engine.playOrPause),
        );
      },
    );
    final previous = ControlButton(
      key: PlayerScreen.previousButton,
      icon: PlayerGlyph.previous,
      label: context.l10n.previous,
      shortcut: 'Shift+P',
      onPressed: tap(osd.onPrevious),
    );
    final back = ControlButton(
      key: PlayerScreen.seekBackButton,
      icon: PlayerGlyph.back10,
      label: context.l10n.back10,
      shortcut: '←',
      onPressed: tap(() => osd.onSeekBy(const Duration(seconds: -10))),
    );
    final forward = ControlButton(
      key: PlayerScreen.seekForwardButton,
      icon: PlayerGlyph.forward10,
      label: context.l10n.forward10,
      shortcut: '→',
      onPressed: tap(() => osd.onSeekBy(const Duration(seconds: 10))),
    );
    final next = switch (osd.onNext) {
      final next? => ControlButton(
        key: PlayerScreen.nextButton,
        icon: PlayerGlyph.next,
        label: context.l10n.next,
        shortcut: 'Shift+N',
        onPressed: tap(next),
      ),
      null => null,
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: playFirst
          ? [
              play,
              SizedBox(width: tokens.space(1)),
              previous,
              back,
              forward,
              ?next,
            ]
          : [previous, back, play, forward, ?next],
    );
  }
}

/// The quality badge, then audio and subtitles (when there is a choice),
/// the side panel, the settings panel, the floating window, the turn
/// (a phone) and full screen.
class _Extras extends StatelessWidget {
  const _Extras({required this.osd, required this.badges});

  final PlayerOsd osd;
  final bool badges;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final session = osd.session;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (badges)
          for (final b in qualityBadges(session))
            Padding(
              padding: EdgeInsets.only(left: tokens.space(1)),
              child: MediaBadge(b, onVideo: true),
            ),
        SizedBox(width: tokens.space(1)),
        // Subtitles first when there are some, else the audio tracks.
        if (session.plan.subtitleStreams.isNotEmpty ||
            session.plan.audioStreams.length > 1)
          ControlButton(
            key: PlayerScreen.subtitleMenu,
            icon: PlayerGlyph.subtitles,
            label: session.plan.subtitleStreams.isNotEmpty
                ? context.l10n.subtitles
                : context.l10n.audio,
            shortcut: 'S',
            active: session.subtitleStreamIndex != null,
            onPressed: () => osd.onMenu(
              session.plan.subtitleStreams.isNotEmpty
                  ? SettingsPage.subtitles
                  : SettingsPage.audio,
            ),
          ),
        if ((osd.panel, osd.onPanel) case (
          final PanelContents panel,
          final VoidCallback onPanel,
        ))
          ControlButton(
            key: PlayerScreen.sidePanelButton,
            icon: panel == PanelContents.episodes
                ? PlayerGlyph.episodes
                : PlayerGlyph.chapters,
            label: panel == PanelContents.episodes
                ? context.l10n.episodes
                : context.l10n.chapters,
            shortcut: 'C',
            onPressed: onPanel,
          ),
        ControlButton(
          key: PlayerScreen.settingsButton,
          icon: PlayerGlyph.settings,
          label: context.l10n.settings,
          onPressed: () => osd.onMenu(SettingsPage.root),
        ),
        if (osd.onFloating case final onFloating?)
          ControlButton(
            key: PlayerScreen.floatingButton,
            icon: PlayerGlyph.floating,
            label: context.l10n.floatingWindow,
            shortcut: 'I',
            onPressed: onFloating,
          ),
        if (osd.onTurn case final onTurn?)
          ControlButton(
            key: PlayerScreen.turnButton,
            icon: PlayerGlyph.rotate,
            label: osd.upright
                ? context.l10n.turnSideways
                : context.l10n.turnUpright,
            onPressed: _keepingUp(onTurn, osd.onInteract),
          ),
        if (osd.onFullscreen case final onFullscreen?)
          ControlButton(
            key: PlayerScreen.fullscreenButton,
            icon: osd.fullscreen
                ? PlayerGlyph.exitFullscreen
                : PlayerGlyph.fullscreen,
            label: osd.fullscreen
                ? context.l10n.exitFullScreen
                : context.l10n.fullScreen,
            shortcut: 'F',
            onPressed: _keepingUp(onFullscreen, osd.onInteract),
          ),
      ],
    );
  }
}

/// Paused: the big play button in the middle; on touch −10 s and +10 s
/// beside it, under the thumb. With a mouse those are in the bar already.
class _CenterPlay extends StatelessWidget {
  const _CenterPlay({
    required this.engine,
    required this.onSeekBy,
    required this.onInteract,
  });

  final PlayerEngine engine;
  final Future<void> Function(Duration) onSeekBy;
  final VoidCallback onInteract;

  @override
  Widget build(BuildContext context) => StreamBuilder<bool>(
    stream: engine.playingStream,
    initialData: engine.playing,
    builder: (_, snap) => (snap.data ?? false)
        ? const SizedBox.shrink()
        : !isTouch(context)
        ? Center(
            child: CenterPlayButton(
              key: PlayerScreen.centerPlayButton,
              onPressed: _keepingUp(engine.play, onInteract),
            ),
          )
        : Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CenterSeekButton(
                  key: PlayerScreen.centerSeekBackButton,
                  icon: PlayerGlyph.back10,
                  label: context.l10n.back10,
                  shortcut: '←',
                  onPressed: _keepingUp(
                    () => onSeekBy(const Duration(seconds: -10)),
                    onInteract,
                  ),
                ),
                SizedBox(width: context.tokens.space(8)),
                CenterPlayButton(
                  key: PlayerScreen.centerPlayButton,
                  onPressed: _keepingUp(engine.play, onInteract),
                ),
                SizedBox(width: context.tokens.space(8)),
                CenterSeekButton(
                  key: PlayerScreen.centerSeekForwardButton,
                  icon: PlayerGlyph.forward10,
                  label: context.l10n.forward10,
                  shortcut: '→',
                  onPressed: _keepingUp(
                    () => onSeekBy(const Duration(seconds: 10)),
                    onInteract,
                  ),
                ),
              ],
            ),
          ),
  );
}

/// What is shown over the video about the stream: its resolution. Whether
/// the server converts it is told in the settings panel.
List<String> qualityBadges(PlayerSession session) {
  final video = session.plan.source.mediaStreams
      .where((s) => s.type == MediaStreamType.video)
      .firstOrNull;
  final height = video?.height ?? 0;
  return [
    if (height >= 2000)
      '4K'
    else if (height >= 1000)
      '1080P'
    else if (height >= 700)
      '720P',
  ];
}

/// At the seek bar's ends: the time played ("0:01"), or with [left] what
/// is left ("−1:52:06"), in fixed-width digits so they do not jiggle as
/// they run.
class _Time extends StatelessWidget {
  const _Time({required this.engine, this.left = false});

  final PlayerEngine engine;
  final bool left;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return StreamBuilder<Duration>(
      stream: engine.durationStream,
      initialData: engine.duration,
      builder: (_, durationSnap) => StreamBuilder<Duration>(
        stream: engine.positionStream,
        initialData: engine.position,
        builder: (_, positionSnap) {
          final duration = durationSnap.data ?? Duration.zero;
          final raw = positionSnap.data ?? Duration.zero;
          final position = raw > duration ? duration : raw;
          return Text(
            left
                ? '−${formatPosition(duration - position)}'
                : formatPosition(position),
            key: left ? PlayerScreen.remainingText : PlayerScreen.positionText,
            style: tokens.timecode.copyWith(
              color: left ? tokens.osdInkMuted : tokens.osdInk,
            ),
          );
        },
      ),
    );
  }
}

/// Mute button and the volume bar (left out on narrow windows); the wheel
/// over either steps the volume by 5.
class _Volume extends StatelessWidget {
  const _Volume({
    required this.engine,
    required this.controller,
    required this.onInteract,
    required this.slider,
  });

  final PlayerEngine engine;
  final PlayerController controller;
  final VoidCallback onInteract;
  final bool slider;

  @override
  Widget build(BuildContext context) => StreamBuilder<bool>(
    stream: engine.mutedStream,
    initialData: engine.muted,
    builder: (_, mutedSnap) => StreamBuilder<double>(
      stream: engine.volumeStream,
      initialData: engine.volume,
      builder: (_, volumeSnap) {
        final muted = mutedSnap.data ?? false;
        final volume = muted ? 0.0 : (volumeSnap.data ?? 100).clamp(0, 100);
        return VolumeWheel(
          onStep: (step) {
            unawaited(controller.changeVolume(5.0 * step));
            onInteract();
          },
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ControlButton(
                key: PlayerScreen.muteButton,
                icon: muted || volume == 0
                    ? PlayerGlyph.mute
                    : (volume < 50
                          ? PlayerGlyph.volumeLow
                          : PlayerGlyph.volume),
                label: muted ? context.l10n.unmute : context.l10n.mute,
                shortcut: 'M',
                active: false,
                onPressed: () {
                  unawaited(controller.toggleMute());
                  onInteract();
                },
              ),
              if (slider)
                VolumeBar(
                  key: PlayerScreen.volumeSlider,
                  volume: volume.toDouble(),
                  onChanged: (v) {
                    unawaited(controller.setVolume(v));
                    onInteract();
                  },
                ),
            ],
          ),
        );
      },
    ),
  );
}

/// "Ends at 21:52": the time of day the video ends, at the current speed;
/// moves on while paused, as the end does.
class _EndsAt extends StatelessWidget {
  const _EndsAt({required this.engine});

  final PlayerEngine engine;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return StreamBuilder<double>(
      stream: engine.rateStream,
      initialData: engine.rate,
      builder: (_, rateSnap) => StreamBuilder<Duration>(
        stream: engine.durationStream,
        initialData: engine.duration,
        builder: (_, durationSnap) => StreamBuilder<Duration>(
          stream: engine.positionStream,
          initialData: engine.position,
          builder: (context, positionSnap) {
            final duration = durationSnap.data ?? Duration.zero;
            if (duration <= Duration.zero) return const SizedBox.shrink();
            final position = positionSnap.data ?? Duration.zero;
            final rate = rateSnap.data ?? 1;
            final left = duration - position;
            final end = DateTime.now().add(
              (left.isNegative ? Duration.zero : left) *
                  (1 / (rate > 0 ? rate : 1)),
            );
            return Text(
              context.l10n.endsAt(TimeOfDay.fromDateTime(end).format(context)),
              key: PlayerScreen.endsAtText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: tokens.osdInkMuted),
            );
          },
        ),
      ),
    );
  }
}
