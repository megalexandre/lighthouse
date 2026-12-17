import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/ticks.dart';
import '../../../../l10n/l10n.dart';
import '../../application/player_controller.dart';
import '../../application/trickplay.dart';
import '../../data/playback_repository.dart';
import '../player_screen.dart';
import 'panel_wheel.dart';
import 'seek_bar.dart';

/// The video's chapters on a [PanelWheel], each with the picture at its
/// start (from the seek bar's thumbnails, when the server made them). It
/// opens with the one playing in the slot and then stays where it is put:
/// the "Playing" mark follows the position, the wheel does not. The
/// chapter in the slot is gone to on a tap or Enter (the one playing, back
/// to its start).
class ChapterWheel extends ConsumerStatefulWidget {
  const ChapterWheel({
    super.key,
    required this.session,
    required this.chapters,
    required this.onSeek,
  });

  final PlayerSession session;
  final List<SeekChapter> chapters;
  final void Function(Duration start) onSeek;

  @override
  ConsumerState<ChapterWheel> createState() => _ChapterWheelState();
}

class _ChapterWheelState extends ConsumerState<ChapterWheel> {
  /// Its own: the seek bar's keeps few tiles, and this wheel needs many.
  late final TrickplayThumbnails? _thumbnails = TrickplayThumbnails.of(
    widget.session.item,
    widget.session.plan.source.id,
    ref.read(playbackRepositoryProvider),
  );
  final _stills = <int, ui.Image>{};

  /// The chapter playing when it opened: the slot's at first.
  late final int _opening = _at(widget.session.engine.position);

  /// The chapter playing, as the position moves on: a new value only when
  /// it changes, not on every tick.
  late final Stream<int> _playing = widget.session.engine.positionStream
      .map(_at)
      .distinct();

  @override
  void initState() {
    super.initState();
    unawaited(_loadStills());
  }

  /// One after the other, the slot's first and then outwards: those in
  /// sight show first.
  Future<void> _loadStills() async {
    final thumbnails = _thumbnails;
    if (thumbnails == null) return;
    final order = [for (var i = 0; i < widget.chapters.length; i++) i]
      ..sort((a, b) => (a - _opening).abs().compareTo((b - _opening).abs()));
    for (final i in order) {
      final still = await thumbnails.still(widget.chapters[i].start);
      if (!mounted) {
        still?.dispose();
        return;
      }
      if (still != null) setState(() => _stills[i] = still);
    }
  }

  @override
  void dispose() {
    for (final still in _stills.values) {
      still.dispose();
    }
    _thumbnails?.dispose();
    super.dispose();
  }

  /// The last chapter started by [position].
  int _at(Duration position) {
    var at = 0;
    for (var i = 0; i < widget.chapters.length; i++) {
      if (widget.chapters[i].start <= position) at = i;
    }
    return at;
  }

  String _title(BuildContext context, int i) =>
      switch (widget.chapters[i].name) {
        final String name when name.isNotEmpty => name,
        _ => context.l10n.chapterNumber(i + 1),
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return StreamBuilder<int>(
      stream: _playing,
      initialData: _opening,
      builder: (context, snap) {
        final playing = snap.data ?? _opening;
        return PanelWheel(
          count: widget.chapters.length,
          initial: _opening,
          previousLabel: l10n.panelPreviousChapter,
          nextLabel: l10n.panelNextChapter,
          onPick: (i) => widget.onSeek(widget.chapters[i].start),
          header: _header,
          row: (
            context,
            i, {
            required near,
            required compact,
            required onTap,
          }) => _row(context, i, playing == i, near, compact, onTap),
        );
      },
    );
  }

  Widget _header(BuildContext context, int at, void Function(int) go) {
    final tokens = context.tokens;
    return Text(
      context.l10n.chapterOfTotal(at + 1, widget.chapters.length),
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: tokens.osdInkMuted),
    );
  }

  Widget _row(
    BuildContext context,
    int i,
    bool playing,
    double near,
    bool compact,
    VoidCallback onTap,
  ) {
    final tokens = context.tokens;
    return PanelWheelRow(
      itemKey: PlayerScreen.panelChapter(i),
      title: _title(context, i),
      detail: formatPosition(widget.chapters[i].start),
      playing: playing,
      near: near,
      compact: compact,
      onTap: onTap,
      picture: switch (_stills[i]) {
        final ui.Image still => RawImage(image: still, fit: BoxFit.cover),
        null => ColoredBox(
          color: tokens.osdTrack,
          child: Icon(Icons.movie_outlined, color: tokens.osdInkMuted),
        ),
      },
    );
  }
}
