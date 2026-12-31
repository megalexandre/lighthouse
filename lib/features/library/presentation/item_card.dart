import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../api/models/base_item_dto.dart';
import '../../../api/models/user_item_data_dto.dart';
import '../../../core/input_kind.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/ticks.dart';
import '../../../core/window_size.dart';
import '../../../l10n/l10n.dart';
import '../../../router.dart';
import '../../../widgets/skeleton.dart';
import '../application/library_providers.dart';
import '../data/library_repository.dart';
import 'card_actions.dart';
import 'card_popover.dart';
import 'library_picture.dart';

/// Shape of an item's picture: posters for movies and series, squares for
/// music, wide for episodes and libraries.
double cardAspectRatio(BaseItemKind kind) => switch (kind) {
  BaseItemKind.episode ||
  BaseItemKind.video ||
  BaseItemKind.collectionFolder ||
  BaseItemKind.userView => 16 / 9,
  BaseItemKind.musicAlbum ||
  BaseItemKind.musicArtist ||
  BaseItemKind.audio => 1,
  _ => 2 / 3,
};

/// Opens [item]: a library or folder as a grid, anything else as a detail
/// page. Pushed, so Back returns to where the user was.
void openItem(BuildContext context, BaseItemDto item) => context.push(
  item.type.isFolder ? Routes.library(item.id) : Routes.item(item.id),
);

/// Where playing [item] starts: where it was left, from the beginning when
/// it was not started or was watched to the end. The server clears the
/// place of a video watched to the end, so a watched one with a place is
/// being watched again, and goes on from there.
Duration resumePosition(BaseItemDto item) =>
    ticksToDuration(item.userData?.playbackPositionTicks ?? 0);

/// Goes on with [item] where it was left: plays it, or reads it. Null for
/// what is not played or read by itself (a series, a folder).
String? goOnRoute(BaseItemDto item) => switch (item.type) {
  BaseItemKind.movie ||
  BaseItemKind.episode ||
  BaseItemKind.video ||
  BaseItemKind.audio => Routes.play(item.id, start: resumePosition(item)),
  BaseItemKind.book => Routes.read(item.id),
  _ => null,
};

/// The item's image, or an icon for its kind while there is none.
class ItemImage extends ConsumerWidget {
  const ItemImage({super.key, required this.item, required this.width});

  final BaseItemDto item;

  /// Logical width it is shown at; the server scales the image to fit.
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pixels = (width * MediaQuery.devicePixelRatioOf(context)).round();
    final url = ref
        .watch(libraryRepositoryProvider)
        .imageUrl(item, maxWidth: pixels);
    final placeholder = ColoredBox(
      // bg-200: the card's surface while its picture loads.
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Center(child: Icon(_iconFor(item), size: width / 4)),
    );
    if (url == null) return placeholder;
    return LibraryPicture(
      url,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => placeholder,
      frameBuilder: (_, child, frame, loaded) =>
          loaded || frame != null ? child : placeholder,
    );
  }

  static IconData _iconFor(BaseItemDto item) => switch (item.type) {
    BaseItemKind.movie || BaseItemKind.video => Icons.movie_outlined,
    BaseItemKind.series ||
    BaseItemKind.season ||
    BaseItemKind.episode => Icons.tv_outlined,
    BaseItemKind.musicAlbum ||
    BaseItemKind.musicArtist ||
    BaseItemKind.audio => Icons.album_outlined,
    BaseItemKind.book => Icons.menu_book_outlined,
    _ => switch (item.collectionType) {
      'movies' => Icons.movie_outlined,
      'tvshows' => Icons.tv_outlined,
      'music' => Icons.library_music_outlined,
      'books' => Icons.auto_stories_outlined,
      _ => Icons.folder_outlined,
    },
  };
}

/// Picture, title and a second line, with watch state on top (the
/// design system's MediaCard).
///
/// - Progress: a 4 px bar along the picture's bottom.
/// - Watched: a 24 px accent disc with a check; else unwatched episodes,
///   the same disc with their count.
/// - Hover or keyboard focus: the card grows a little (4 %, from its
///   bottom), lifts (`shadow-poster`), the picture gets the accent ring,
///   and a play disc shows on it: a click there plays (or reads) at once,
///   anywhere else opens the item.
class ItemCard extends ConsumerStatefulWidget {
  const ItemCard({
    super.key,
    required this.item,
    required this.width,
    this.aspectRatio,
    this.goesOn = false,
    this.leavesResume = false,
    this.autofocus = false,
  });

  static Key keyFor(String itemId) => Key('item.$itemId');
  static Key playKeyFor(String itemId) => Key('item.$itemId.play');

  /// The progress bar along the picture's bottom (only when started).
  static const progressBar = Key('item.progress');

  /// The check of a watched (or read) item, on its card and on its row in
  /// a season.
  static const watchedMark = Key('item.watchedMark');

  /// The mark of a series of books (a folder of them), its covers stacked.
  static const seriesMark = Key('item.seriesMark');

  /// The cover behind a series' own: its second book.
  static const seriesBack = Key('item.seriesBack');

  /// Height of the two text lines under the picture at the default font
  /// size, and the least they get.
  static const textHeight = 48.0;

  /// Lines the name gets under a picture of [aspectRatio]: two under a
  /// poster (tall and narrow, so a name of three words is cut), one under
  /// the rest.
  static int titleLinesFor(double aspectRatio) => aspectRatio < 1 ? 2 : 1;

  /// Height of the text under the picture at the user's font size (a
  /// phone's accessibility setting makes it larger): the name in
  /// [titleLines] and the subtitle.
  static double textHeightOf(BuildContext context, {int titleLines = 1}) {
    final theme = Theme.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    double line(TextStyle? style) {
      final painter = TextPainter(
        text: TextSpan(text: 'Ag', style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final height = painter.height;
      painter.dispose();
      return height;
    }

    final title = line(theme.textTheme.titleSmall);
    final lines =
        context.tokens.space(2) +
        title * titleLines +
        line(theme.textTheme.bodySmall);
    return math.max(textHeight + title * (titleLines - 1), lines);
  }

  /// Room a row leaves above and below its cards, so a card that grows on
  /// hover (and its focus ring) is not cut.
  static const hoverRoom = 12.0;

  final BaseItemDto item;
  final double width;

  /// Defaults to [cardAspectRatio] of the item's kind.
  final double? aspectRatio;

  /// A tap plays (or reads) the item from where it was left instead of
  /// opening its page: the card is in a row of what the user is in the
  /// middle of. The page stays a long press or the hover panel away. Its
  /// subtitle says how much is left of a video.
  final bool goesOn;

  /// The card is in Continue watching: its panel and actions can take it
  /// off.
  final bool leavesResume;

  /// It takes the focus when its screen opens (on a TV, [focusOnOpen]).
  final bool autofocus;

  /// How long the mouse rests on a card before its panel opens (the
  /// theme's `cardHover: expand`).
  static const expandDelay = Duration(milliseconds: 450);

  /// Total height of a card [width] wide.
  static double heightFor(
    BuildContext context,
    double width,
    double aspectRatio,
  ) =>
      width / aspectRatio +
      textHeightOf(context, titleLines: titleLinesFor(aspectRatio));

  @override
  ConsumerState<ItemCard> createState() => _ItemCardState();
}

class _ItemCardState extends ConsumerState<ItemCard> {
  bool _hovered = false;
  bool _focused = false;

  // The expanding panel (CardPopover), when the theme has it.
  final _pictureKey = GlobalKey();
  final _popover = OverlayPortalController();
  Timer? _openTimer;
  Timer? _closeTimer;

  /// The remote's center held down: its actions open when it runs out.
  Timer? _holdTimer;
  Rect? _origin;
  final _scrolls = <ScrollPosition>[];

  @override
  void dispose() {
    _openTimer?.cancel();
    _closeTimer?.cancel();
    _holdTimer?.cancel();
    _stopWatchingScrolls();
    super.dispose();
  }

  /// Whether this card opens the panel under the mouse.
  bool _expands(BuildContext context) =>
      context.tokens.components.cardHover == CardHoverStyle.expand &&
      // Narrower windows keep the plain hover (no room for the panel).
      WindowSize.of(context).atLeast(WindowSize.expanded) &&
      switch (item.type) {
        BaseItemKind.movie ||
        BaseItemKind.episode ||
        BaseItemKind.series ||
        BaseItemKind.video ||
        BaseItemKind.book => true,
        _ => false,
      };

  void _mouseEnter(PointerEnterEvent event) {
    if (event.kind != PointerDeviceKind.mouse || !_expands(context)) return;
    _closeTimer?.cancel();
    if (_popover.isShowing) return;
    _openTimer?.cancel();
    _openTimer = Timer(ItemCard.expandDelay, _open);
  }

  void _mouseExit(PointerExitEvent _) {
    _openTimer?.cancel();
    if (_popover.isShowing) _closeSoon();
  }

  void _open() {
    if (!mounted) return;
    final box = _pictureKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached) return;
    _origin = box.localToGlobal(Offset.zero) & box.size;
    // Scrolling (the row or the page) closes it: it would float off its
    // card.
    for (
      var scrollable = Scrollable.maybeOf(context);
      scrollable != null;
      scrollable = Scrollable.maybeOf(scrollable.context)
    ) {
      _scrolls.add(scrollable.position..addListener(_close));
    }
    setState(_popover.show);
  }

  /// Leaving the card for the panel over it is not leaving.
  void _closeSoon() {
    _closeTimer?.cancel();
    _closeTimer = Timer(const Duration(milliseconds: 100), _close);
  }

  void _close() {
    _openTimer?.cancel();
    _closeTimer?.cancel();
    _stopWatchingScrolls();
    if (mounted && _popover.isShowing) setState(_popover.hide);
  }

  void _stopWatchingScrolls() {
    for (final p in _scrolls) {
      p.removeListener(_close);
    }
    _scrolls.clear();
  }

  /// On a remote, holding the center (as long as a long press) or the
  /// menu key opens the card's actions, as the long press does on touch;
  /// a short press opens the card. Without actions for the item the keys
  /// do what they always do.
  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (!_hasActions) return KeyEventResult.ignored;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.contextMenu when event is KeyDownEvent:
        _showActions();
        return KeyEventResult.handled;
      case LogicalKeyboardKey.select:
        switch (event) {
          case KeyDownEvent():
            _holdTimer?.cancel();
            _holdTimer = Timer(kLongPressTimeout, () {
              if (mounted) _showActions();
            });
          case KeyUpEvent():
            if (_holdTimer?.isActive ?? false) _activate();
            _holdTimer?.cancel();
            _holdTimer = null;
        }
        return KeyEventResult.handled;
      default:
        return KeyEventResult.ignored;
    }
  }

  /// Whether the card has a sheet of actions, as of the last build.
  bool _hasActions = false;

  void _showActions() => unawaited(
    CardActions.show(context, item, leavesResume: widget.leavesResume),
  );

  /// What a tap on the card does.
  void _activate() {
    final route = widget.goesOn ? goOnRoute(item) : null;
    if (route == null) return openItem(context, item);
    unawaited(context.push(route));
  }

  BaseItemDto get item => widget.item;
  double get _aspect => widget.aspectRatio ?? cardAspectRatio(item.type);

  bool get _keyboard =>
      FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
  bool get _lifted => _hovered || (_focused && _keyboard);

  /// Where the play disc goes: playback, or the reader; none for what
  /// opens as a page of its own (series, seasons, folders).
  String? get _playRoute => switch (item.type) {
    BaseItemKind.movie ||
    BaseItemKind.episode ||
    BaseItemKind.video ||
    BaseItemKind.audio => Routes.play(item.id),
    BaseItemKind.book => Routes.read(item.id),
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    _hasActions = CardActions.offeredOn(ref, item);
    final tokens = context.tokens;
    final still = MediaQuery.disableAnimationsOf(context);
    // Posters (tall) get the small radius, landscape cards the medium.
    final radius = BorderRadius.circular(
      _aspect < 1 ? tokens.radiusSm : tokens.radiusMd,
    );

    final expands = _expands(context);
    final picture = _Picture(
      key: _pictureKey,
      item: item,
      width: widget.width,
      aspectRatio: _aspect,
      radius: radius,
      lifted: _lifted,
      playRoute: _playRoute,
      showsWatched: !widget.goesOn,
    );

    final card = SizedBox(
      key: ItemCard.keyFor(item.id),
      width: widget.width,
      child: AnimatedScale(
        scale: _lifted && !still ? 1.04 : 1,
        alignment: Alignment.bottomCenter,
        duration: const Duration(milliseconds: 150),
        child: Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onKeyEvent: _onKey,
          child: InkWell(
            autofocus: widget.autofocus,
            borderRadius: radius,
            // The lift is the hover and focus feedback; no grey wash.
            hoverColor: Colors.transparent,
            focusColor: Colors.transparent,
            // With the panel, the mouse opens it instead of lifting the
            // card (the keyboard still lifts it).
            onHover: (h) => setState(() => _hovered = h && !expands),
            onFocusChange: (f) => setState(() => _focused = f),
            onTap: _activate,
            // On touch the long press does what the hover panel does.
            onLongPress: isTouch(context) && _hasActions ? _showActions : null,
            // A right click: the same actions, for a mouse without the
            // hover panel (Lanterna, narrow windows).
            onSecondaryTap: _hasActions ? _showActions : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                picture,
                _Caption(
                  item: item,
                  titleLines: ItemCard.titleLinesFor(_aspect),
                  goesOn: widget.goesOn,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (!expands) return card;
    return OverlayPortal(
      controller: _popover,
      overlayChildBuilder: (_) => CardPopover(
        item: item,
        origin: _origin ?? Rect.zero,
        onEnter: () => _closeTimer?.cancel(),
        onExit: _closeSoon,
        onDone: _close,
        leavesResume: widget.leavesResume,
      ),
      child: MouseRegion(onEnter: _mouseEnter, onExit: _mouseExit, child: card),
    );
  }
}

/// The card's picture: rounded, lifted (shadow and focus ring) while
/// hovered or focused, with the play disc then, the watched check or the
/// count of unplayed episodes, and the progress bar once started.
class _Picture extends ConsumerWidget {
  const _Picture({
    super.key,
    required this.item,
    required this.width,
    required this.aspectRatio,
    required this.radius,
    required this.lifted,
    required this.playRoute,
    required this.showsWatched,
  });

  final BaseItemDto item;
  final double width;
  final double aspectRatio;
  final BorderRadius radius;
  final bool lifted;

  /// Where the play disc goes; null: no disc.
  final String? playRoute;

  /// Whether a watched item shows its check. Not in a row of what the user
  /// is in the middle of: there a watched item is being watched again, and
  /// the bar tells how far.
  final bool showsWatched;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final primary = Theme.of(context).colorScheme.primary;
    // A series' marks go on its front cover, not on the one behind.
    final marks = 8 + _FolderPicture.behind(ref, item, width);
    final data = item.userData;
    final progress = (data?.playedPercentage ?? 0) / 100;
    final unplayed = data?.unplayedItemCount ?? 0;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: lifted ? tokens.shadowPoster : const [],
      ),
      foregroundDecoration: lifted
          ? BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: primary,
                width: 2,
                strokeAlign: BorderSide.strokeAlignOutside,
              ),
            )
          : null,
      child: ClipRRect(
        borderRadius: radius,
        child: AspectRatio(
          aspectRatio: aspectRatio,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (item.type == BaseItemKind.folder)
                _FolderPicture(item: item, width: width)
              else
                ItemImage(item: item, width: width),
              if (playRoute case final route? when lifted)
                _PlayOverlay(item: item, route: route),
              if (showsWatched && (data?.played ?? false))
                Positioned(
                  key: ItemCard.watchedMark,
                  top: 8,
                  right: marks,
                  child: const _Disc(
                    size: 24,
                    child: Icon(Icons.check, size: 16),
                  ),
                )
              else if (unplayed > 0)
                Positioned(
                  top: 8,
                  right: marks,
                  child: _Disc(size: 24, child: Text('$unplayed')),
                ),
              if (progress > 0)
                Positioned(
                  key: ItemCard.progressBar,
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 4,
                  child: _Progress(progress),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Over a lifted card: a shade and the play (or read) disc.
class _PlayOverlay extends StatelessWidget {
  const _PlayOverlay({required this.item, required this.route});

  final BaseItemDto item;
  final String route;

  @override
  Widget build(BuildContext context) {
    final book = item.type == BaseItemKind.book;
    return ColoredBox(
      color: context.tokens.mediaShade.withValues(alpha: 0.35),
      child: Center(
        child: _Disc(
          key: ItemCard.playKeyFor(item.id),
          size: 48,
          tooltip: book ? context.l10n.read : context.l10n.play,
          onTap: () => context.push(route),
          child: Icon(book ? Icons.auto_stories : Icons.play_arrow, size: 28),
        ),
      ),
    );
  }
}

/// How much was watched or read, in the primary colour on a shade.
class _Progress extends StatelessWidget {
  const _Progress(this.fraction);

  final double fraction;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.tokens.mediaShade.withValues(alpha: 0.5),
    child: FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: fraction.clamp(0, 1),
      child: ColoredBox(color: Theme.of(context).colorScheme.primary),
    ),
  );
}

/// A folder's picture. A series of books (a folder of them: a manga's
/// volumes, an author's books) shows them as a pile, as a bookshop app
/// does: the folder's cover (the server makes it from its first book) in
/// front, its second book's peeking out behind, and the series mark. Any
/// other folder, or one not listed yet, has its own picture.
class _FolderPicture extends ConsumerWidget {
  const _FolderPicture({required this.item, required this.width});

  final BaseItemDto item;
  final double width;

  /// The width of the cover in front, of the card's: the rest is the one
  /// behind.
  static const _front = 0.86;

  /// How much of [item]'s card, [width] wide, is the cover behind: none
  /// unless it is a series of books with two or more.
  static double behind(WidgetRef ref, BaseItemDto item, double width) {
    if (item.type != BaseItemKind.folder) return 0;
    final series = ref.watch(bookSeriesProvider(item.id)).value;
    return series?.second == null ? 0 : width * (1 - _front);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final series = ref.watch(bookSeriesProvider(item.id)).value;
    if (series == null) return ItemImage(item: item, width: width);
    final tokens = context.tokens;
    final second = series.second;
    final cover = second == null ? 1.0 : _front;
    // The folder's own picture (the server makes one from its first book),
    // else its first book's.
    final hasOwn =
        ref.watch(libraryRepositoryProvider).imageUrl(item, maxWidth: 1) !=
        null;
    final front = hasOwn ? item : series.first;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (second != null)
          Align(
            alignment: Alignment.centerRight,
            child: FractionallySizedBox(
              key: ItemCard.seriesBack,
              widthFactor: _front,
              heightFactor: 0.92,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(tokens.radiusSm),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ItemImage(item: second, width: width * _front),
                    // Behind, in the front cover's shade.
                    ColoredBox(
                      color: tokens.mediaShade.withValues(alpha: 0.35),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: cover,
            heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                boxShadow: [
                  if (second != null)
                    BoxShadow(
                      color: tokens.mediaShade.withValues(alpha: 0.5),
                      blurRadius: 8,
                      offset: const Offset(2, 0),
                    ),
                ],
              ),
              child: ClipRRect(
                // A book's edge: its corners round, as the card's do.
                borderRadius: BorderRadius.horizontal(
                  right: Radius.circular(tokens.radiusSm),
                ),
                child: ItemImage(item: front, width: width * cover),
              ),
            ),
          ),
        ),
        Positioned(
          key: ItemCard.seriesMark,
          // On the front cover, in its corner.
          right: behind(ref, item, width) + 8,
          bottom: 8,
          child: Semantics(
            label: context.l10n.seriesOfBooks,
            child: const _Disc(
              size: 24,
              child: Icon(Icons.collections_bookmark, size: 14),
            ),
          ),
        ),
      ],
    );
  }
}

/// The text under the picture: the name, in up to [titleLines], and the
/// subtitle when the item has one: a series of books, how many.
class _Caption extends ConsumerWidget {
  const _Caption({
    required this.item,
    required this.titleLines,
    required this.goesOn,
  });

  final BaseItemDto item;
  final int titleLines;

  /// See [ItemCard.goesOn].
  final bool goesOn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final series = item.type == BaseItemKind.folder
        ? ref.watch(bookSeriesProvider(item.id)).value
        : null;
    final subtitle = series != null
        ? context.l10n.bookVolumes(series.count)
        : cardSubtitle(item, context.l10n, goesOn: goesOn);
    return SizedBox(
      height: ItemCard.textHeightOf(context, titleLines: titleLines),
      child: Padding(
        padding: EdgeInsets.only(top: context.tokens.space(2)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.name,
              maxLines: titleLines,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall,
            ),
            if (subtitle != null)
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
          ],
        ),
      ),
    );
  }
}

/// An [ItemCard] still loading, inside a [Skeleton]: its picture and its
/// two lines, at the card's size.
class CardSkeleton extends StatelessWidget {
  const CardSkeleton({
    super.key,
    required this.width,
    this.aspectRatio = 2 / 3,
  });

  final double width;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    return SizedBox(
      width: width,
      height: ItemCard.heightFor(context, width, aspectRatio),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Bone(
            width: width,
            height: width / aspectRatio,
            radius: aspectRatio < 1 ? tokens.radiusSm : tokens.radiusMd,
          ),
          SizedBox(height: tokens.space(2)),
          Bone.text(context, text.titleSmall, width: width * 0.8),
          Bone.text(context, text.bodySmall, width: width * 0.45),
        ],
      ),
    );
  }
}

/// "Test Show · S1:E2" for an episode, the artist for an album, how much
/// is read for a book, the year otherwise. In a row of what the user is in
/// the middle of ([goesOn]), a video started says how much is left
/// instead of its year, or after its episode number.
String? cardSubtitle(
  BaseItemDto item,
  AppLocalizations l10n, {
  bool goesOn = false,
}) {
  final left = goesOn ? _timeLeft(item, l10n) : null;
  return switch (item.type) {
    BaseItemKind.episode => [
      ?item.seriesName,
      ?episodeNumber(item, l10n),
      ?left,
    ].join(' · '),
    BaseItemKind.movie || BaseItemKind.video when left != null => left,
    _ => _subtitle(item, l10n),
  };
}

/// "14m left" for a video started, else null.
String? _timeLeft(BaseItemDto item, AppLocalizations l10n) {
  final length = ticksToDuration(item.runTimeTicks ?? 0);
  final left = length - resumePosition(item);
  if (resumePosition(item) == Duration.zero || left <= Duration.zero) {
    return null;
  }
  return l10n.timeLeft(formatRuntime(left, l10n));
}

String? _subtitle(BaseItemDto item, AppLocalizations l10n) =>
    switch (item.type) {
      BaseItemKind.musicAlbum || BaseItemKind.audio => item.albumArtist,
      BaseItemKind.book => switch (item.userData) {
        UserItemDataDto(played: true) => l10n.bookRead,
        UserItemDataDto(playedPercentage: final double p) when p > 0 =>
          l10n.bookPercentRead(p.round()),
        _ => item.productionYear?.toString(),
      },
      _ => item.productionYear?.toString(),
    };

/// "S1:E2", or null when the numbers are unknown or [item] is no episode:
/// a season's or a track's number is no episode's ("E2" under a season's
/// name).
String? episodeNumber(BaseItemDto item, AppLocalizations l10n) {
  if (item.type != BaseItemKind.episode) return null;
  final (season, episode) = (item.parentIndexNumber, item.indexNumber);
  if (episode == null) return null;
  return season == null
      ? l10n.episodeOnly(episode)
      : l10n.episodeNumber(season, episode);
}

/// A round accent disc: the watched check, the unwatched count, the play
/// button on hover.
class _Disc extends StatelessWidget {
  const _Disc({
    super.key,
    required this.size,
    required this.child,
    this.onTap,
    this.tooltip,
  });

  final double size;
  final Widget child;
  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final disc = SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.primary,
          shape: BoxShape.circle,
        ),
        child: Center(
          child: DefaultTextStyle.merge(
            style: Theme.of(context).textTheme.labelMedium!
                .copyWith(color: scheme.onPrimary, fontWeight: FontWeight.w700),
            child: IconTheme.merge(
              data: IconThemeData(color: scheme.onPrimary),
              child: child,
            ),
          ),
        ),
      ),
    );
    if (onTap == null) return disc;
    return Tooltip(
      message: tooltip ?? '',
      child: GestureDetector(onTap: onTap, child: disc),
    );
  }
}
