import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../api/models/base_item_dto.dart';
import '../../../core/failure.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/ticks.dart';
import '../../../l10n/l10n.dart';
import '../../../router.dart';
import '../../player/data/playback_repository.dart';
import '../application/library_providers.dart';
import '../data/library_repository.dart';
import 'item_card.dart';

/// The panel a card opens under the mouse when the theme asks for it
/// (`components.cardHover: expand`, the streaming variation's card): a
/// wide picture with the progress, the title, a white Play (or Resume)
/// button, round "watched" and "details" buttons (and, in Continue
/// watching, one that takes the video off it), the rating, year and
/// length, and three lines of overview.
///
/// It grows out of the card ([origin], the card's picture on screen) and
/// sits centred on it, inside the window. The list items have no overview:
/// the whole item is fetched as it opens.
class CardPopover extends ConsumerStatefulWidget {
  const CardPopover({
    super.key,
    required this.item,
    required this.origin,
    required this.onEnter,
    required this.onExit,
    required this.onDone,
    this.leavesResume = false,
  });

  final BaseItemDto item;
  final Rect origin;

  /// The card is in Continue watching: the panel can take it off.
  final bool leavesResume;

  /// The pointer came onto / left the panel.
  final VoidCallback onEnter;
  final VoidCallback onExit;

  /// Something in it was chosen: close it.
  final VoidCallback onDone;

  static const panel = Key('card.popover');
  static const playButton = Key('card.popover.play');
  static const watchedButton = Key('card.popover.watched');
  static const infoButton = Key('card.popover.info');
  static const leaveResumeButton = Key('card.popover.leaveResume');

  /// Undo in the snack bar after a video left Continue watching (from the
  /// panel or a card's actions).
  static const undoButton = Key('card.leaveResume.undo');
  static const picture = Key('card.popover.picture');
  static const title = Key('card.popover.title');
  static const progress = Key('card.popover.progress');

  /// Its width for a card picture [width] wide.
  static double widthFor(double width) => (width * 1.55).clamp(380, 520);

  /// Room kept for the part under the picture, to keep it on screen.
  static const bodyHeight = 260.0;

  /// Kept clear at the top: the top bar (the floating one is 72 high)
  /// and a gap.
  static const topBarRoom = 80.0;

  @override
  ConsumerState<CardPopover> createState() => _CardPopoverState();
}

class _CardPopoverState extends ConsumerState<CardPopover>
    with SingleTickerProviderStateMixin {
  late final _grow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  );
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    unawaited(_grow.forward());
  }

  @override
  void dispose() {
    _grow.dispose();
    super.dispose();
  }

  BaseItemDto get _full =>
      ref.watch(itemProvider(widget.item.id)).value ?? widget.item;

  void _go(String route) {
    widget.onDone();
    unawaited(context.push(route));
  }

  Future<void> _toggleWatched(bool played) async {
    setState(() => _saving = true);
    await setWatched(context, ref, widget.item.id, watched: !played);
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final origin = widget.origin;
    final width = CardPopover.widthFor(origin.width);
    final pictureHeight = width * 9 / 16;
    final left = (origin.center.dx - width / 2)
        .clamp(16.0, math.max(16.0, screen.width - width - 16))
        .toDouble();
    // Below the top bar (the variation keeps it under the bar).
    final minTop = MediaQuery.paddingOf(context).top + CardPopover.topBarRoom;
    final top = (origin.center.dy - pictureHeight / 2)
        .clamp(
          minTop,
          math.max(
            minTop,
            screen.height - pictureHeight - CardPopover.bodyHeight - 8,
          ),
        )
        .toDouble();
    final still = MediaQuery.disableAnimationsOf(context);
    final curve = CurvedAnimation(
      parent: _grow,
      curve: const Cubic(0.2, 0.8, 0.2, 1),
    );
    final fade = CurvedAnimation(
      parent: _grow,
      curve: const Interval(0, 0.57, curve: Curves.easeOut),
    );
    // Grows from the card's own size and place.
    final from = origin.width / width;
    final pivot = Offset(origin.center.dx - left, origin.center.dy - top);

    return Positioned(
      left: left,
      top: top,
      width: width,
      child: MouseRegion(
        onEnter: (_) => widget.onEnter(),
        onExit: (_) => widget.onExit(),
        child: AnimatedBuilder(
          animation: _grow,
          builder: (context, child) {
            final scale = still ? 1.0 : from + (1 - from) * curve.value;
            return Opacity(
              opacity: still ? 1 : fade.value,
              child: Transform(
                transform: Matrix4.identity()
                  ..translateByDouble(pivot.dx, pivot.dy, 0, 1)
                  ..scaleByDouble(scale, scale, 1, 1)
                  ..translateByDouble(-pivot.dx, -pivot.dy, 0, 1),
                child: child,
              ),
            );
          },
          child: _panel(context, width),
        ),
      ),
    );
  }

  Widget _panel(BuildContext context, double width) {
    final item = _full;
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final data = item.userData;
    final played = data?.played ?? false;
    final progress = (data?.playedPercentage ?? 0) / 100;
    final pixels = (width * MediaQuery.devicePixelRatioOf(context)).round();
    final picture = ref
        .watch(libraryRepositoryProvider)
        .backdropUrl(item, maxWidth: pixels);

    final (:label, :icon, :route) = cardMainAction(
      item,
      context.l10n,
      next: cardNextEpisode(ref, item),
    );
    final facts = [
      ?item.productionYear?.toString(),
      if (item.type == BaseItemKind.series && (item.childCount ?? 0) > 0)
        context.l10n.seasonCount(item.childCount!)
      else if (item.runTimeTicks case final int t
          when t > 0 && item.type != BaseItemKind.book)
        formatRuntime(ticksToDuration(t), context.l10n),
    ];
    final context2 = switch (item.type) {
      BaseItemKind.episode => [
        ?item.seriesName,
        ?episodeNumber(item, context.l10n),
      ].join(' · '),
      _ => null,
    };
    // On the page, so the theme's colours: in Prime's dark mode, white
    // ink on a panel between bg-000 and bg-100.
    final scheme = theme.colorScheme;
    final ink = scheme.onSurface;
    final muted = scheme.onSurfaceVariant;

    final corners = BorderRadius.circular(10);
    // The shadow outside the panel: inside its clip it would darken the
    // panel itself (unseen on a dark panel, grey on a light one).
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: corners,
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.75),
            blurRadius: 48,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Material(
        key: CardPopover.panel,
        color: Color.lerp(scheme.surfaceContainerLowest, scheme.surface, 0.7),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: corners,
          side: BorderSide(color: ink.withValues(alpha: 0.06)),
        ),
        shadowColor: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              key: CardPopover.picture,
              onTap: () => _go(Routes.item(item.id)),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: ColoredBox(
                  color: scheme.surfaceContainer,
                  child: picture == null
                      ? ItemImage(item: item, width: width)
                      : Image.network(
                          picture.toString(),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              ItemImage(item: item, width: width),
                        ),
                ),
              ),
            ),
            if (progress > 0 && progress < 1)
              SizedBox(
                key: CardPopover.progress,
                height: 4,
                child: ColoredBox(
                  color: ink.withValues(alpha: 0.25),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: progress,
                    child: ColoredBox(color: theme.colorScheme.primary),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    key: CardPopover.title,
                    onTap: () => _go(Routes.item(item.id)),
                    child: Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: ink,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  if (context2 != null && context2.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      context2,
                      style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton.icon(
                          key: CardPopover.playButton,
                          onPressed: () => _go(route),
                          icon: Icon(icon, size: 26),
                          label: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          style: ButtonStyle(
                            fixedSize: const WidgetStatePropertyAll(
                              Size.fromHeight(52),
                            ),
                            shape: WidgetStatePropertyAll(
                              RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            // Prime's white button: the ink as the fill.
                            backgroundColor: WidgetStateProperty.resolveWith(
                              (s) => s.contains(WidgetState.hovered)
                                  ? Color.lerp(ink, muted, 0.2)
                                  : ink,
                            ),
                            foregroundColor: WidgetStatePropertyAll(
                              scheme.surfaceContainerLowest,
                            ),
                            iconColor: WidgetStatePropertyAll(
                              scheme.surfaceContainerLowest,
                            ),
                            overlayColor: const WidgetStatePropertyAll(
                              Colors.transparent,
                            ),
                            textStyle: WidgetStatePropertyAll(
                              theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      _Round(
                        key: CardPopover.watchedButton,
                        tooltip: played
                            ? context.l10n.markUnwatched
                            : context.l10n.markWatched,
                        icon: Icons.check,
                        on: played,
                        onPressed: _saving
                            ? null
                            : () => unawaited(_toggleWatched(played)),
                      ),
                      if (widget.leavesResume) ...[
                        const SizedBox(width: 12),
                        _Round(
                          key: CardPopover.leaveResumeButton,
                          tooltip: context.l10n.removeFromResume,
                          icon: Icons.playlist_remove,
                          onPressed: () {
                            // It reads the context before the panel goes.
                            unawaited(leaveResume(context, item));
                            widget.onDone();
                          },
                        ),
                      ],
                      const SizedBox(width: 12),
                      _Round(
                        key: CardPopover.infoButton,
                        tooltip: context.l10n.details,
                        icon: Icons.info_outline,
                        onPressed: () => _go(Routes.item(item.id)),
                      ),
                    ],
                  ),
                  if (facts.isNotEmpty || item.officialRating != null) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        if (item.officialRating case final String rating) ...[
                          DecoratedBox(
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: ink.withValues(alpha: 0.35),
                              ),
                              borderRadius: BorderRadius.circular(3),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              child: Text(
                                rating,
                                style: tokens.overline.copyWith(
                                  color: ink,
                                  letterSpacing: 0,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Flexible(
                          child: Text(
                            facts.join('   '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: muted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (item.overview case final String overview
                      when overview.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      overview,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Round extends StatelessWidget {
  const _Round({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.on = false,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool on;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      isSelected: on,
      iconSize: 26,
      icon: Icon(icon),
      style: ButtonStyle(
        fixedSize: const WidgetStatePropertyAll(Size.square(52)),
        foregroundColor: WidgetStatePropertyAll(
          on ? scheme.surfaceContainerLowest : ink,
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => on
              ? ink
              : ink.withValues(
                  alpha: s.contains(WidgetState.hovered) ? 0.32 : 0.2,
                ),
        ),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
    );
  }
}

/// A card's main action, on its panel and its long-press sheet: a book
/// read or read on; a series played from [next], its next episode (the
/// first, when not started; see [continueSeriesProvider]), or its
/// episodes when there is none;
/// anything else played or resumed.
({String label, IconData icon, String route}) cardMainAction(
  BaseItemDto item,
  AppLocalizations l10n, {
  BaseItemDto? next,
}) {
  final position = resumePosition(item);
  final resumable = position > Duration.zero;
  return switch (item.type) {
    BaseItemKind.series => switch (next) {
      final BaseItemDto e => (
        label: switch (episodeNumber(e, l10n)) {
          final String number => l10n.playEpisode(number),
          null => l10n.play,
        },
        icon: Icons.play_arrow,
        route: Routes.play(e.id, start: resumePosition(e)),
      ),
      null => (
        label: l10n.episodes,
        icon: Icons.list,
        route: Routes.item(item.id),
      ),
    },
    BaseItemKind.book => (
      label: resumable ? l10n.continueReading : l10n.read,
      icon: Icons.auto_stories,
      route: Routes.read(item.id),
    ),
    _ => (
      label: resumable ? l10n.resume : l10n.play,
      icon: Icons.play_arrow,
      route: Routes.play(item.id, start: position),
    ),
  };
}

/// The episode a series card's main action plays: none for anything but
/// a series.
BaseItemDto? cardNextEpisode(WidgetRef ref, BaseItemDto item) =>
    item.type == BaseItemKind.series
    ? ref.watch(continueSeriesProvider(item.id)).value
    : null;

/// Marks [itemId] watched or not on the server; a failure is said in a
/// snack bar.
Future<void> setWatched(
  BuildContext context,
  WidgetRef ref,
  String itemId, {
  required bool watched,
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final l10n = context.l10n;
  try {
    await ref
        .read(playbackRepositoryProvider)
        .setPlayed(itemId, played: watched);
    ref.read(watchStateProvider.notifier).changed();
  } on Failure catch (e) {
    messenger?.showSnackBar(SnackBar(content: Text(e.describe(l10n))));
  }
}

/// Takes [item] off Continue watching. The server lists there what has a
/// place kept, so the place goes; the snack bar's Undo puts it back. It
/// reads [context] at once and then works on the app's container, not a
/// card's ref: the card, and its panel or sheet, are gone by the time Undo
/// is tapped.
Future<void> leaveResume(BuildContext context, BaseItemDto item) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final l10n = context.l10n;
  final container = ProviderScope.containerOf(context, listen: false);
  final place = resumePosition(item);
  Future<bool> setPlace(Duration position) async {
    try {
      await container
          .read(playbackRepositoryProvider)
          .setPosition(item.id, position);
      container.read(watchStateProvider.notifier).changed();
      return true;
    } on Failure catch (e) {
      messenger?.showSnackBar(SnackBar(content: Text(e.describe(l10n))));
      return false;
    }
  }

  if (!await setPlace(Duration.zero)) return;
  messenger?.showSnackBar(
    SnackBar(
      content: Text(l10n.removedFromResume),
      action: SnackBarAction(
        key: CardPopover.undoButton,
        label: l10n.undo,
        onPressed: () => unawaited(setPlace(place)),
      ),
    ),
  );
}
