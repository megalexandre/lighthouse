import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../../../core/input_kind.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/l10n.dart';
import '../../../widgets/osd_panel.dart';
import '../../../widgets/skeleton.dart';
import '../application/reader_controller.dart';
import '../data/book_document.dart';
import '../data/highlight.dart';
import 'highlight_menu.dart';
import 'reader_screen.dart';

/// The book's contents, the user's bookmarks and (in a book whose text can
/// be selected) their highlights and notes, side by side in tabs.
class ContentsDrawer extends StatefulWidget {
  const ContentsDrawer({
    super.key,
    required this.session,
    required this.onGoTo,
    required this.onRemoveBookmark,
    required this.onRemoveHighlight,
    required this.voicePlaying,
    required this.onPlayVoice,
  });

  final ReaderSession session;

  /// Go to a fraction of the book.
  final ValueChanged<double> onGoTo;

  /// Removes the bookmarks on a page (0-based).
  final ValueChanged<int> onRemoveBookmark;
  final ValueChanged<Highlight> onRemoveHighlight;

  /// The voice note playing (its path), and how to play or stop one.
  final ValueListenable<String?> voicePlaying;
  final ValueChanged<Highlight> onPlayVoice;

  @override
  State<ContentsDrawer> createState() => _ContentsDrawerState();
}

class _ContentsDrawerState extends State<ContentsDrawer> {
  /// Read once per book.
  static final _contents = Expando<Future<List<TocEntry>>>();

  Future<List<TocEntry>> get _toc =>
      _contents[widget.session.document] ??= widget.session.document.contents();

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final notes = session.annotations;
    final tokens = context.tokens;
    // The glass panel of the player's episodes, inset from the window's
    // edges: the drawer itself only carries it in and out.
    return Drawer(
      width: OsdPanel.widthIn(context) + 2 * tokens.space(4),
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      shape: const RoundedRectangleBorder(),
      child: SafeArea(
        right: false,
        child: Padding(
          padding: EdgeInsets.all(tokens.space(4)),
          child: OsdPanel(
            child: DefaultTabController(
              length: notes ? 3 : 2,
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.only(top: tokens.space(1)),
                    child: TabBar(
                      labelPadding: EdgeInsets.symmetric(
                        horizontal: tokens.space(2),
                      ),
                      tabs: [
                        Tab(
                          key: ReaderScreen.contentsTab,
                          text: context.l10n.contents,
                        ),
                        Tab(
                          key: ReaderScreen.bookmarksTab,
                          text: context.l10n.bookmarks,
                        ),
                        if (notes)
                          Tab(
                            key: ReaderScreen.notesTab,
                            text: context.l10n.notes,
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: FutureBuilder(
                      future: _toc,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const _ContentsSkeleton();
                        }
                        final toc = snapshot.data ?? const <TocEntry>[];
                        return TabBarView(
                          children: [
                            for (final list in [
                              _contentsList(context, session, toc),
                              _bookmarksList(context, session, toc),
                              if (notes) _notesList(context, session),
                            ])
                              // Each list's own: the rows' ink stays inside
                              // it as it scrolls, not over the tabs.
                              Material(
                                type: MaterialType.transparency,
                                child: list,
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The rows a little in from the panel's edges, as the wheel's are.
  static EdgeInsets _listPadding(BuildContext context) =>
      EdgeInsets.all(context.tokens.space(2));

  /// The entry [fraction] falls under: the last one at or before it.
  static TocEntry? _entryAt(List<TocEntry> toc, double fraction) =>
      toc.lastWhere((e) => e.fraction <= fraction + 1e-9, orElse: () => _none);
  static const _none = TocEntry('', -1);

  Widget _contentsList(
    BuildContext context,
    ReaderSession session,
    List<TocEntry> toc,
  ) {
    if (toc.isEmpty) {
      return _Empty(context.l10n.noContents);
    }
    final document = session.document;
    final current = _entryAt(toc, document.fractionOf(session.page));
    // Before the first entry (a cover), the first.
    final focused = identical(current, _none) ? toc.first : current;
    final tokens = context.tokens;
    // The one being read framed as the player's wheel frames its slot.
    final slot = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(tokens.radiusLg),
      side: BorderSide(color: tokens.osdAccent, width: 2),
    );
    return ListView(
      padding: _listPadding(context),
      children: [
        for (final entry in toc)
          ListTile(
            // On a TV the contents open on where the reader is.
            autofocus: identical(entry, focused) && focusOnOpen(context),
            dense: entry.depth > 0,
            selected: identical(entry, current),
            shape: identical(entry, current) ? slot : null,
            contentPadding: EdgeInsets.only(
              left: 12.0 + 16 * entry.depth.clamp(0, 4),
              right: 12,
            ),
            title: Text(
              entry.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: document.pageCount == 0
                ? null
                : Text('${document.pageAt(entry.fraction) + 1}'),
            onTap: () => widget.onGoTo(entry.fraction),
          ),
      ],
    );
  }

  Widget _bookmarksList(
    BuildContext context,
    ReaderSession session,
    List<TocEntry> toc,
  ) {
    if (session.bookmarks.isEmpty) {
      return _Empty(context.l10n.noBookmarks);
    }
    final document = session.document;
    // One line a page: two devices may each have marked it.
    final pages = <int, double>{};
    for (final b in session.bookmarks) {
      pages.putIfAbsent(document.pageAt(b.at), () => b.at);
    }
    return ListView(
      padding: _listPadding(context),
      children: [
        for (final MapEntry(key: page, value: fraction) in pages.entries)
          ListTile(
            leading: const Icon(Icons.bookmark),
            title: Text(context.l10n.page(page + 1)),
            subtitle: switch (_entryAt(toc, fraction)) {
              final TocEntry e when e.fraction >= 0 => Text(
                e.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              _ => null,
            },
            trailing: IconButton(
              tooltip: context.l10n.removeBookmark,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => widget.onRemoveBookmark(page),
            ),
            onTap: () => widget.onGoTo(fraction),
          ),
      ],
    );
  }
}

extension on _ContentsDrawerState {
  Widget _notesList(BuildContext context, ReaderSession session) {
    if (session.highlights.isEmpty) {
      return _Empty(context.l10n.noNotes);
    }
    final document = session.document;
    final theme = Theme.of(context);
    return ListView(
      padding: _ContentsDrawerState._listPadding(context),
      children: [
        for (final h in session.highlights)
          ListTile(
            leading: Container(
              width: 6,
              height: 40,
              decoration: BoxDecoration(
                color: h.color.color,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            title: Text(h.text, maxLines: 3, overflow: TextOverflow.ellipsis),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (h.note.isNotEmpty)
                  Text(
                    h.note,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                if (h.hasVoice)
                  ValueListenableBuilder(
                    valueListenable: widget.voicePlaying,
                    builder: (context, playing, _) {
                      final on = h.hasVoice && playing == h.voice;
                      return Row(
                        children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            tooltip: on
                                ? context.l10n.stopVoice
                                : context.l10n.playVoice,
                            icon: Icon(
                              on
                                  ? Icons.stop_circle_outlined
                                  : Icons.play_circle_outline,
                            ),
                            onPressed: () => widget.onPlayVoice(h),
                          ),
                          Flexible(
                            child: Text(
                              context.l10n.voiceNote(clockText(h.voiceLength)),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                if (document.pageCount > 0)
                  Text(
                    context.l10n.page(
                      document.pageAt(document.fractionAt(h.start)) + 1,
                    ),
                  ),
              ],
            ),
            trailing: IconButton(
              tooltip: context.l10n.removeHighlight,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => widget.onRemoveHighlight(h),
            ),
            onTap: () => widget.onGoTo(document.fractionAt(h.start)),
          ),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(color: context.tokens.osdInkMuted),
      ),
    ),
  );
}

/// The contents while the book reads them: rows shaped as its entries.
class _ContentsSkeleton extends StatelessWidget {
  const _ContentsSkeleton();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyLarge;
    return Skeleton(
      onMedia: true,
      child: ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 10,
        itemBuilder: (context, i) => Padding(
          // As a ListTile in the list: 20 px aside, 56 px tall.
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              // Not all as long, as titles are not.
              Bone.text(context, style, width: 120.0 + (i * 37) % 90),
              const Spacer(),
              Bone.text(context, style, width: 24),
            ],
          ),
        ),
      ),
    );
  }
}
