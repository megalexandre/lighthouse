import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../api/models/base_item_dto.dart';
import '../../../../api/models/playback_report.dart';
import '../../../../l10n/l10n.dart';
import '../../../settings/application/settings_providers.dart';
import '../../../streaming/domain/quality_choice.dart';
import '../../../streaming/presentation/quality_labels.dart';
import '../../application/player_controller.dart';
import '../../data/tracks.dart';
import '../player_screen.dart';
import 'settings_menu.dart';

/// The settings panel with this item's tracks: audio, subtitles (Off
/// first), quality and speed. A failed change says so.
class TrackMenu extends ConsumerWidget {
  const TrackMenu({
    super.key,
    required this.menuKey,
    required this.page,
    required this.session,
    required this.controller,
    required this.onClose,
  });

  /// On the menu itself: Esc asks it to go back a level.
  final GlobalKey<SettingsMenuState> menuKey;
  final SettingsPage page;
  final PlayerSession session;
  final PlayerController controller;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = session.engine;
    final plan = session.plan;
    // What Automatic came to, when it is less than the file.
    final now = plan.converted ? plan.limit : null;
    return SettingsMenu(
      key: menuKey,
      initialPage: page,
      audio: [
        for (final s in session.plan.audioStreams)
          (
            value: s.index,
            label: trackLabel(s, context.l10n),
            detail: trackDetail(s, context.l10n),
            key: PlayerScreen.audioItem(s.index),
          ),
      ],
      selectedAudio: session.audioStreamIndex,
      onAudio: (i) => reportFailure(
        context,
        controller.selectAudio(i),
        context.l10n.trackChangeFailed,
      ),
      subtitles: [
        (
          value: null,
          label: context.l10n.subtitlesOff,
          detail: null,
          key: PlayerScreen.subtitleOff,
        ),
        for (final s in session.plan.subtitleStreams)
          (
            value: s.index,
            label: trackLabel(s, context.l10n),
            detail: trackDetail(s, context.l10n),
            key: PlayerScreen.subtitleItem(s.index),
          ),
      ],
      selectedSubtitle: session.subtitleStreamIndex,
      onSubtitle: (i) => reportFailure(
        context,
        controller.selectSubtitle(i),
        context.l10n.trackChangeFailed,
      ),
      qualities: [
        // A song takes little: Settings is enough. A download is the file
        // as it is.
        if (session.item.type != BaseItemKind.audio && !plan.local)
          for (final choice in qualityChoices)
            (
              value: choice,
              label: qualityLabel(choice, context.l10n),
              detail: choice is AutomaticQuality && now != null
                  ? bitrateLabel(now, context.l10n)
                  : null,
              key: SettingsMenu.qualityItem(choice),
            ),
      ],
      selectedQuality:
          ref.watch(qualityProvider).value ?? const AutomaticQuality(),
      onQuality: (choice) => reportFailure(
        context,
        controller.selectQuality(choice),
        context.l10n.qualityChangeFailed,
      ),
      rate: engine.rate,
      onRate: (r) => unawaited(engine.setRate(r)),
      playMethod: switch (session.plan.method) {
        _ when plan.local => context.l10n.downloaded,
        PlayMethod.directPlay => context.l10n.directPlay,
        PlayMethod.directStream => context.l10n.directStream,
        PlayMethod.transcode => context.l10n.transcoding,
      },
      onClose: onClose,
    );
  }
}
