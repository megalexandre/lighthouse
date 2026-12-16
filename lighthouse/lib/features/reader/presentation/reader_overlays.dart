import 'package:material_ui/material_ui.dart';

import '../../../api/models/base_item_dto.dart';
import '../../../core/input_kind.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/l10n.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/focus_ring.dart';
import '../../../widgets/focus_traversal.dart';
import '../../library/presentation/item_card.dart';
import '../application/chapters.dart';
import '../application/reader_controller.dart';
import 'reader_chrome.dart';
import 'reader_screen.dart';

/// Beside the cover, where the left page would be: the book's title,
/// author and length, and the way in. Drawn on the desk in [ink].
class CoverCard extends StatelessWidget {
  const CoverCard({
    super.key,
    required this.session,
    required this.chapters,
    required this.ink,
    required this.onStart,
    required this.onContents,
  });

  final ReaderSession session;
  final List<Chapter> chapters;
  final Color ink;
  final VoidCallback onStart;
  final VoidCallback onContents;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final muted = ink.withValues(alpha: 0.7);
    final authors = [
      for (final p in session.item.people)
        if (p.type == 'Author') p.name,
    ];
    final document = session.document;
    final minutes = document.textLength > 0
        ? minutesToRead(document.textLength)
        : null;
    final titled = chapters.where((c) => c.title != null).length;
    final facts = [
      l10n.coverPages(session.pageCount),
      if (titled > 1) l10n.coverChapters(titled),
      if (minutes != null)
        minutes >= 90
            ? l10n.coverReadingHours((minutes / 60).round())
            : l10n.coverReadingMinutes(minutes),
    ];
    return LayoutBuilder(
      builder: (context, constraints) => Padding(
        padding: EdgeInsets.all(constraints.maxWidth * 0.08),
        child: Align(
          alignment: Alignment.centerRight,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Column(
                key: ReaderScreen.coverCard,
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (authors.isNotEmpty)
                    Text(
                      authors.join(', ').toUpperCase(),
                      style: text.labelMedium?.copyWith(
                        color: muted,
                        letterSpacing: 1.2,
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    session.item.name,
                    style: text.headlineSmall?.copyWith(
                      color: ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    facts.join(' · '),
                    style: text.bodySmall?.copyWith(color: muted),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        key: ReaderScreen.coverStart,
                        onPressed: onStart,
                        icon: const Icon(Icons.menu_book),
                        label: Text(l10n.coverStart),
                      ),
                      OutlinedButton.icon(
                        key: ReaderScreen.coverContents,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: ink,
                          side: BorderSide(color: muted),
                        ),
                        onPressed: onContents,
                        icon: const Icon(Icons.toc),
                        label: Text(l10n.contents),
                      ),
                    ],
                  ),
                  if (!isTouch(context)) ...[
                    const SizedBox(height: 10),
                    Text(
                      l10n.coverTurnHint('→'),
                      style: text.bodySmall?.copyWith(color: muted),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Over a book's last page: the next volume of its series, its cover and
/// name, to read now (turning the page on opens it too); without one, that
/// the book has ended, and the way out. Hidden, it stays hidden for that
/// book. As the player's Up next card is drawn, but without a countdown: a
/// page takes as long as it takes.
class EndCard extends StatelessWidget {
  const EndCard({
    super.key,
    required this.book,
    required this.next,
    required this.onReadNext,
    required this.onClose,
    required this.onHide,
  });

  static const width = 360.0;
  static const _cover = 56.0;

  final BaseItemDto book;

  /// The next volume; null when none follows.
  final BaseItemDto? next;
  final VoidCallback onReadNext;
  final VoidCallback onClose;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final next = this.next;
    return Container(
      key: ReaderScreen.endCard,
      constraints: const BoxConstraints(maxWidth: width),
      padding: EdgeInsets.all(tokens.space(4)),
      decoration: BoxDecoration(
        color: tokens.osdSurface,
        borderRadius: BorderRadius.circular(tokens.radiusLg),
        boxShadow: tokens.shadowMenu,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (next != null) ...[
                SizedBox(
                  width: _cover,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(tokens.radiusSm),
                    child: AspectRatio(
                      aspectRatio: 2 / 3,
                      child: ItemImage(item: next, width: _cover),
                    ),
                  ),
                ),
                SizedBox(width: tokens.space(4)),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      next != null ? l10n.bookEndNext : l10n.bookEnd,
                      style: tokens.overline.copyWith(
                        color: tokens.osdInkMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      (next ?? book).name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium?.copyWith(color: tokens.osdInk),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: tokens.space(3)),
          Row(
            children: [
              Expanded(
                child: next != null
                    ? AppButton(
                        key: ReaderScreen.readNextButton,
                        icon: Icons.menu_book,
                        label: l10n.readNow,
                        onPressed: onReadNext,
                      )
                    : AppButton(
                        key: ReaderScreen.closeBookButton,
                        icon: Icons.arrow_back,
                        label: l10n.closeBook,
                        onPressed: onClose,
                      ),
              ),
              SizedBox(width: tokens.space(2)),
              AppButton.ghost(
                key: ReaderScreen.hideEndButton,
                label: l10n.hide,
                onPressed: onHide,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The page-turning keys over the screen's edges ([ReaderScreen.edge]),
/// while the shortcut hints are shown; the controls show theirs (see
/// [ReaderChrome.hints]).
class ShortcutHints extends StatelessWidget {
  const ShortcutHints({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.tokens;
    Widget zone(List<String> keys, String what, Alignment align) => Container(
      margin: const EdgeInsets.symmetric(vertical: 96, horizontal: 12),
      decoration: BoxDecoration(
        color: tokens.osdSurface.withValues(alpha: 0.35),
        border: Border.all(color: tokens.osdInkMuted),
        borderRadius: BorderRadius.circular(tokens.radiusLg),
      ),
      child: Align(
        alignment: align,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              for (final key in keys) KeyCap(key),
              Text(
                what,
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: tokens.osdInk),
              ),
            ],
          ),
        ),
      ),
    );
    return IgnorePointer(
      key: ReaderScreen.hints,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: tokens.osdScrim.withValues(alpha: 0.25)),
          Row(
            children: [
              Expanded(
                child: zone(
                  ['←', l10n.keyPageUp, l10n.keyHome],
                  l10n.hintBack,
                  Alignment.centerLeft,
                ),
              ),
              const Spacer(flex: 2),
              Expanded(
                child: zone(
                  ['→', l10n.keyPageDown, l10n.keySpace, l10n.keyEnd],
                  l10n.hintNext,
                  Alignment.centerRight,
                ),
              ),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 72,
            child: Center(
              child: ReaderIsland(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Text(
                  l10n.hintsHide,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: tokens.osdInk),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// After a search: the query, which match the reader is on, and the way
/// to the others; ✕ ends the search.
class MatchNavigator extends StatelessWidget {
  const MatchNavigator({
    super.key,
    required this.query,
    required this.index,
    required this.count,
    required this.onPrevious,
    required this.onNext,
    required this.onClose,
    this.onQuery,
  });

  final String query;
  final int index;
  final int count;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onClose;

  /// Opens the search again, with the query.
  final VoidCallback? onQuery;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    return ReaderIsland(
      key: ReaderScreen.matchNavigator,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: InkWell(
              onTap: onQuery,
              borderRadius: BorderRadius.circular(tokens.radiusMd),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.search, size: 18, color: tokens.osdInkMuted),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        l10n.searchQuoted(query),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyMedium?.copyWith(color: tokens.osdInk),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            l10n.matchOf(index + 1, count),
            key: ReaderScreen.matchText,
            style: text.bodySmall?.copyWith(color: tokens.osdInkMuted),
          ),
          IconButton(
            key: ReaderScreen.previousMatchButton,
            color: tokens.osdInk,
            tooltip: l10n.previousMatch,
            icon: const Icon(Icons.keyboard_arrow_up),
            onPressed: count > 1 ? onPrevious : null,
          ),
          // On a TV the next match has the focus when the search is done
          // (the close, with only one): the center walks the matches.
          TakeFocus(
            enabled: focusOnOpen(context),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  key: ReaderScreen.nextMatchButton,
                  color: tokens.osdInk,
                  tooltip: l10n.nextMatch,
                  icon: const Icon(Icons.keyboard_arrow_down),
                  onPressed: count > 1 ? onNext : null,
                ),
                IconButton(
                  key: ReaderScreen.closeMatchesButton,
                  color: tokens.osdInk,
                  tooltip: l10n.closeMatches,
                  icon: const Icon(Icons.close),
                  onPressed: onClose,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Asks for a page: a number from 1 to [count], or a percentage ("50%").
/// Pops the page (0-based), found for a percentage by [pageAt].
class GoToPageDialog extends StatefulWidget {
  const GoToPageDialog({super.key, required this.count, required this.pageAt});

  final int count;
  final int Function(double fraction) pageAt;

  @override
  State<GoToPageDialog> createState() => _GoToPageDialogState();
}

class _GoToPageDialogState extends State<GoToPageDialog> {
  final _text = TextEditingController();
  bool _invalid = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  /// The page asked for, or null when there is none such.
  int? get _page {
    final text = _text.text.trim().replaceAll(' ', '');
    if (text.endsWith('%')) {
      final percent = double.tryParse(
        text.substring(0, text.length - 1).replaceAll(',', '.'),
      );
      if (percent == null || percent < 0 || percent > 100) return null;
      return widget.pageAt(percent / 100);
    }
    final page = int.tryParse(text);
    if (page == null || page < 1 || page > widget.count) return null;
    return page - 1;
  }

  void _go() {
    final page = _page;
    if (page == null) return setState(() => _invalid = true);
    Navigator.of(context).pop(page);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.goToPage),
      content: SizedBox(
        width: 320,
        child: TextField(
          key: ReaderScreen.goToPageField,
          controller: _text,
          autofocus: true,
          keyboardType: TextInputType.text,
          onChanged: (_) {
            if (_invalid) setState(() => _invalid = false);
          },
          onSubmitted: (_) => _go(),
          decoration: InputDecoration(
            helperText: l10n.goToPageHint(widget.count),
            errorText: _invalid ? l10n.goToPageInvalid : null,
            border: const OutlineInputBorder(),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ).withFocusRing(context),
        FilledButton(
          key: ReaderScreen.goToPageButton,
          onPressed: _go,
          child: Text(l10n.go),
        ).withFocusRing(context),
      ],
    );
  }
}
