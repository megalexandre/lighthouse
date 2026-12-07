import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../api/models/base_item_dto.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/l10n.dart';
import '../../../../widgets/error_retry.dart';
import '../../../../widgets/player_glyph.dart';
import '../../../../widgets/skeleton.dart';
import '../../application/play_queue.dart';
import '../../application/player_controller.dart';
import '../player_screen.dart';
import 'chapter_wheel.dart';
import 'control_button.dart';
import 'episode_wheel.dart';
import 'seek_bar.dart';

/// What the player's side panel shows for an item: an episode, its
/// series' episodes; a video with chapters, the chapters.
enum PanelContents {
  episodes,
  chapters;

  /// Null: nothing worth a panel (a movie with one chapter or none, a
  /// song).
  static PanelContents? of(BaseItemDto item, List<SeekChapter> chapters) =>
      switch (item) {
        BaseItemDto(type: BaseItemKind.episode, seriesId: String()) => episodes,
        BaseItemDto(type: BaseItemKind.audio) => null,
        _ when chapters.length > 1 => PanelContents.chapters,
        _ => null,
      };
}

/// The panel on the right of the player, over the picture: the series'
/// episodes ([EpisodeWheel]) or the movie's chapters ([ChapterWheel]), both
/// on a wheel. Keys: the arrows roll it, Enter picks, Esc closes.
class PlayerSidePanel extends StatelessWidget {
  const PlayerSidePanel({
    super.key,
    required this.contents,
    required this.session,
    required this.chapters,
    required this.onPlay,
    required this.onSeek,
    required this.onClose,
  });

  /// How wide it is: about four tenths of the window, between these.
  static const minWidth = 300.0;
  static const maxWidth = 400.0;

  /// Its pictures' width.
  static const thumbWidth = 112.0;

  final PanelContents contents;
  final PlayerSession session;
  final List<SeekChapter> chapters;
  final void Function(BaseItemDto episode) onPlay;
  final void Function(Duration start) onSeek;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final window = MediaQuery.sizeOf(context);
    final width = math.min(
      window.width - 2 * tokens.space(4),
      (window.width * 0.42).clamp(minWidth, maxWidth),
    );
    final theme = Theme.of(context);
    return SafeArea(
      left: false,
      child: Padding(
        padding: EdgeInsets.all(tokens.space(4)),
        child: Align(
          alignment: Alignment.centerRight,
          child: SizedBox(
            key: PlayerScreen.sidePanel,
            width: width,
            // The picture and controls behind it blurred, so its text
            // reads on any frame (its surface is see-through).
            child: ClipRRect(
              borderRadius: BorderRadius.circular(tokens.radiusLg),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                child: Material(
                  color: tokens.osdSurface,
                  child: FocusScope(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            tokens.space(4),
                            tokens.space(2),
                            tokens.space(1),
                            0,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  contents == PanelContents.episodes
                                      ? context.l10n.episodes
                                      : context.l10n.chapters,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: tokens.osdInk,
                                  ),
                                ),
                              ),
                              ControlButton(
                                key: PlayerScreen.sidePanelClose,
                                icon: PlayerGlyph.close,
                                label: context.l10n.close,
                                shortcut: 'Esc',
                                onPressed: onClose,
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: switch (contents) {
                            PanelContents.episodes => _Episodes(
                              playing: session.item,
                              onPlay: onPlay,
                              onClose: onClose,
                            ),
                            PanelContents.chapters => ChapterWheel(
                              session: session,
                              chapters: chapters,
                              onSeek: onSeek,
                            ),
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The series' episodes, once loaded: a wheel through every season, the
/// playing one in its slot.
class _Episodes extends ConsumerWidget {
  const _Episodes({
    required this.playing,
    required this.onPlay,
    required this.onClose,
  });

  final BaseItemDto playing;
  final void Function(BaseItemDto episode) onPlay;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = seriesEpisodesProvider(playing.seriesId!);
    return switch (ref.watch(provider)) {
      AsyncData(value: final episodes) => EpisodeWheel(
        episodes: episodes,
        playing: playing,
        onPlay: onPlay,
        onClose: onClose,
      ),
      AsyncError(:final error) => Center(
        child: ErrorRetry(
          error: error,
          onRetry: () => ref.invalidate(provider),
        ),
      ),
      _ => const _PanelSkeleton(),
    };
  }
}

/// The episodes while they load: rows shaped as the wheel's, in the
/// player's dark colours.
class _PanelSkeleton extends StatelessWidget {
  const _PanelSkeleton();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    return Skeleton(
      onMedia: true,
      child: ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 12,
        itemBuilder: (_, i) => Padding(
          padding: EdgeInsets.symmetric(
            horizontal: tokens.space(5),
            vertical: tokens.space(2),
          ),
          child: Row(
            children: [
              Bone(
                width: PlayerSidePanel.thumbWidth,
                height: PlayerSidePanel.thumbWidth * 9 / 16,
              ),
              SizedBox(width: tokens.space(3)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FractionallySizedBox(
                      widthFactor: i.isEven ? 0.8 : 0.6,
                      child: Bone.text(context, text.bodyMedium),
                    ),
                    Bone.text(context, text.bodySmall, width: 48),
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
