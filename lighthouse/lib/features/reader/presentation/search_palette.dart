import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/input_kind.dart';
import '../../../core/log.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/l10n.dart';
import '../application/chapters.dart';
import '../data/book_document.dart';
import '../data/search.dart';
import 'reader_chrome.dart';
import 'reader_screen.dart';

/// What the reader chose in the search: [hits] for [query], and the one
/// to go to.
@immutable
class SearchChoice {
  const SearchChoice(this.query, this.hits, this.index);

  final String query;
  final List<SearchHit> hits;
  final int index;

  SearchHit get hit => hits[index];
}

/// Searches [document] and asks which match to go to; null when closed
/// without one. Opens with [query] already typed (a search to refine).
Future<SearchChoice?> showSearchPalette(
  BuildContext context, {
  required BookDocument document,
  required List<Chapter> chapters,
  String query = '',
}) => showGeneralDialog<SearchChoice>(
  context: context,
  barrierDismissible: true,
  barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
  barrierColor: Colors.black54,
  transitionDuration: const Duration(milliseconds: 150),
  pageBuilder: (_, _, _) =>
      SearchPalette(document: document, chapters: chapters, query: query),
);

/// The search over the book: a field, and the matches as the reader
/// types, under the chapter each is in. ↑ ↓ choose one, Enter (or a
/// remote's center) goes to it.
/// At the top of the window; on touch, the whole screen.
class SearchPalette extends StatefulWidget {
  const SearchPalette({
    super.key,
    required this.document,
    required this.chapters,
    this.query = '',
  });

  final BookDocument document;
  final List<Chapter> chapters;
  final String query;

  /// How long typing pauses before the book is searched.
  static const pause = Duration(milliseconds: 250);

  @override
  State<SearchPalette> createState() => _SearchPaletteState();
}

class _SearchPaletteState extends State<SearchPalette> {
  late final _text = TextEditingController(text: widget.query)
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.query.length,
    );
  Timer? _wait;

  /// The matches of [_searched]; null before the first search.
  List<SearchHit>? _hits;
  String _searched = '';
  int _chosen = 0;

  /// Counts searches: one that ends after a newer one started is dropped.
  int _search = 0;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    if (widget.query.isNotEmpty) unawaited(_run());
  }

  @override
  void dispose() {
    _wait?.cancel();
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _changed(String _) {
    _wait?.cancel();
    _wait = Timer(SearchPalette.pause, () => unawaited(_run()));
  }

  Future<void> _run() async {
    final query = _text.text;
    final search = ++_search;
    if (searchQuery(query).isEmpty) {
      return setState(() {
        _hits = null;
        _searched = '';
      });
    }
    List<SearchHit> hits;
    try {
      hits = await widget.document.search(query);
    } on Object catch (e) {
      log.warning('reader', 'search failed', e);
      hits = const [];
    }
    if (!mounted || search != _search) return;
    setState(() {
      _hits = hits;
      _searched = query;
      _chosen = 0;
    });
  }

  void _choose() {
    final hits = _hits;
    if (hits == null || hits.isEmpty) return;
    Navigator.of(context).pop(SearchChoice(_searched.trim(), hits, _chosen));
  }

  void _move(int by) {
    final hits = _hits;
    if (hits == null || hits.isEmpty) return;
    setState(() => _chosen = (_chosen + by).clamp(0, hits.length - 1));
    final row = _rows[_chosen]?.currentContext;
    if (row != null) {
      unawaited(
        Scrollable.ensureVisible(
          row,
          alignmentPolicy: by > 0
              ? ScrollPositionAlignmentPolicy.keepVisibleAtEnd
              : ScrollPositionAlignmentPolicy.keepVisibleAtStart,
        ),
      );
    }
  }

  final _rows = <int, GlobalKey>{};

  @override
  Widget build(BuildContext context) {
    final touch = isTouch(context);
    final tokens = context.tokens;
    final l10n = context.l10n;
    final hits = _hits;
    final panel = Material(
      key: ReaderScreen.searchPalette,
      color: tokens.osdSurface,
      borderRadius: touch ? null : BorderRadius.circular(tokens.radiusLg),
      clipBehavior: Clip.antiAlias,
      child: IconTheme.merge(
        data: IconThemeData(color: tokens.osdInkMuted),
        child: Column(
          mainAxisSize: touch ? MainAxisSize.max : MainAxisSize.min,
          children: [
            CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
                    _move(1),
                const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
                    _move(-1),
                // A remote's center, as Enter: once there is a match to go
                // to (before, it is the field's, for the TV's keyboard).
                if (hits != null && hits.isNotEmpty)
                  const SingleActivator(LogicalKeyboardKey.select): _choose,
              },
              child: TextField(
                key: ReaderScreen.searchField,
                controller: _text,
                autofocus: true,
                onChanged: _changed,
                onSubmitted: (_) => _choose(),
                textInputAction: TextInputAction.search,
                style: TextStyle(color: tokens.osdInk, fontSize: 16),
                cursorColor: tokens.osdAccent,
                decoration: InputDecoration(
                  hintText: l10n.searchInBook,
                  hintStyle: TextStyle(color: tokens.osdInkMuted),
                  prefixIcon: touch
                      ? IconButton(
                          tooltip: l10n.back,
                          icon: const Icon(Icons.arrow_back),
                          onPressed: () => Navigator.of(context).pop(),
                        )
                      : const Icon(Icons.search),
                  suffix: hits == null
                      ? null
                      : Text(
                          hits.length >= searchLimit
                              ? l10n.searchFoundMany(searchLimit)
                              : l10n.searchFound(hits.length),
                          key: ReaderScreen.searchCount,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: tokens.osdInkMuted),
                        ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                ),
              ),
            ),
            if (hits != null && hits.isNotEmpty) ...[
              Divider(height: 1, color: tokens.osdTrack),
              Flexible(
                fit: touch ? FlexFit.tight : FlexFit.loose,
                child: _results(context, hits),
              ),
            ],
            if (!touch) ...[
              Divider(height: 1, color: tokens.osdTrack),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: DefaultTextStyle.merge(
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: tokens.osdInkMuted),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const KeyCap('↑ ↓'),
                      Text(l10n.searchChoose),
                      const SizedBox(width: 10),
                      KeyCap(l10n.keyEnter),
                      Text(l10n.searchGoTo),
                      const SizedBox(width: 10),
                      KeyCap(l10n.keyEsc),
                      Text(l10n.searchClose),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
    if (touch) return SafeArea(child: panel);
    final size = MediaQuery.sizeOf(context);
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.only(top: 64),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: math.min(640, size.width - 32),
              maxHeight: size.height * 0.7,
            ),
            child: panel,
          ),
        ),
      ),
    );
  }

  Widget _results(BuildContext context, List<SearchHit> hits) {
    final tokens = context.tokens;
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final chapters = widget.chapters;
    // A heading for each chapter with matches, with how many.
    final rows = <Widget>[];
    int? lastChapter;
    for (var i = 0; i < hits.length; i++) {
      final hit = hits[i];
      final chapter = chapterAt(chapters, hit.fraction);
      if (chapter != lastChapter && chapters.length > 1) {
        lastChapter = chapter;
        var count = 0;
        for (var j = i; j < hits.length; j++) {
          if (chapterAt(chapters, hits[j].fraction) != chapter) break;
          count++;
        }
        rows.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    (chapters[chapter].title ?? l10n.searchBeforeChapters)
                        .toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelSmall?.copyWith(
                      color: tokens.osdInkMuted,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                Text(
                  '$count',
                  style: text.labelSmall?.copyWith(color: tokens.osdInkMuted),
                ),
              ],
            ),
          ),
        );
      }
      final key = _rows.putIfAbsent(i, GlobalKey.new);
      final chosen = i == _chosen;
      rows.add(
        InkWell(
          key: key,
          onTap: () {
            setState(() => _chosen = i);
            _choose();
          },
          child: Container(
            key: ReaderScreen.searchResult(i),
            padding: const EdgeInsets.fromLTRB(13, 8, 16, 8),
            decoration: BoxDecoration(
              color: chosen ? tokens.osdHover : null,
              border: Border(
                left: BorderSide(
                  width: 3,
                  color: chosen ? tokens.osdAccent : Colors.transparent,
                ),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: hit.before),
                        TextSpan(
                          text: hit.match,
                          style: TextStyle(
                            color: tokens.osdInk,
                            fontWeight: FontWeight.w700,
                            backgroundColor: tokens.accent2.withValues(
                              alpha: 0.35,
                            ),
                          ),
                        ),
                        TextSpan(text: hit.after),
                      ],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium?.copyWith(color: tokens.osdInkMuted),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  l10n.pageShort(widget.document.pageAt(hit.fraction) + 1),
                  style: text.labelSmall?.copyWith(color: tokens.osdInkMuted),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return SingleChildScrollView(
      controller: _scroll,
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: rows,
      ),
    );
  }
}
