import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show Offset, Size, TextRange;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show EdgeInsets;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../api/models/base_item_dto.dart';
import '../../../core/failure.dart';
import '../../../core/log.dart';
import '../../downloads/application/local_media.dart';
import '../../library/application/library_providers.dart';
import '../../offline/application/watch_log_controller.dart';
import '../../offline/data/watch_log.dart';
import '../data/book_document.dart';
import '../data/book_repository.dart';
import '../data/book_source.dart';
import '../data/bookmark.dart';
import '../data/epub/epub_layout.dart';
import '../data/highlight.dart';
import '../data/reader_fonts.dart';
import '../data/reading_position.dart';
import '../data/voice_note.dart';
import 'reader_preferences.dart';
import 'reading_direction.dart';

/// Opens a downloaded book (tests swap in their own documents).
final bookOpenerProvider =
    Provider<Future<BookDocument> Function(BookSource source)>((_) => openBook);

/// A book open in the reader, and the page shown (0-based).
@immutable
class ReaderSession {
  const ReaderSession({
    required this.item,
    required this.document,
    required this.page,
    this.bookmarks = const [],
    this.highlights = const [],
    this.annotations = false,
    this.linkedFrom,
    this.contents = const [],
  });

  final BaseItemDto item;
  final BookDocument document;
  final int page;

  /// The user's bookmarks, in the book's order (see
  /// [BookRepository.bookmarks]).
  final List<Bookmark> bookmarks;

  /// The user's highlights and notes, in the book's order (see
  /// [BookRepository.highlights]).
  final List<Highlight> highlights;

  /// Whether highlights and notes are offered: the book has text, and the
  /// server keeps them (see [BookRepository.highlightsKept]). Without,
  /// selected text can only be copied.
  final bool annotations;

  /// Where the reader was when they followed a link (a fraction of the
  /// book), until they go back there.
  final double? linkedFrom;

  /// The book's table of contents (see [BookDocument.contents]): the
  /// chapters on the ruler, the one the reader is in.
  final List<TocEntry> contents;

  int get pageCount => document.pageCount;
  bool get onLastPage => page == pageCount - 1;

  /// Whether a bookmark falls on the page shown.
  bool get bookmarked => isBookmarked(page);

  /// Whether a bookmark falls on page [index].
  bool isBookmarked(int index) =>
      bookmarks.any((b) => document.pageAt(b.at) == index);

  ReaderSession copyWith({
    int? page,
    List<Bookmark>? bookmarks,
    List<Highlight>? highlights,
    bool? annotations,
    double? Function()? linkedFrom,
  }) => ReaderSession(
    item: item,
    document: document,
    page: page ?? this.page,
    bookmarks: bookmarks ?? this.bookmarks,
    highlights: highlights ?? this.highlights,
    annotations: annotations ?? this.annotations,
    linkedFrom: linkedFrom == null ? this.linkedFrom : linkedFrom(),
    contents: contents,
  );
}

final readerControllerProvider = AsyncNotifierProvider.autoDispose
    .family<ReaderController, ReaderSession, String>(ReaderController.new);

/// Reads one book: downloads and opens it at the saved place, turns pages,
/// and keeps the server up to date (the place, once the reader stays on a
/// page for [saveDelay]; "read" on reaching the last page).
class ReaderController extends AsyncNotifier<ReaderSession> {
  ReaderController(this.itemId);

  final String itemId;

  /// Turning several pages quickly saves only where the reader stops.
  static const saveDelay = Duration(seconds: 1);

  Timer? _saveTimer;

  /// The place to save, taken when the page was turned to (an EPUB's page
  /// numbers change with the window; its place does not).
  ({int position, bool last})? _unsaved;
  bool _markedRead = false;
  ReaderSession? _session;
  late final BookRepository _books = ref.read(bookRepositoryProvider);
  late final WatchLogController _watch = ref.read(watchLogProvider.notifier);
  late final ReaderFonts _fonts = ref.read(readerFontsProvider);

  @override
  Future<ReaderSession> build() async {
    ref.onDispose(_release);
    // Read before the first await: the reader can close while the book
    // downloads, and a closed controller's ref cannot be read.
    final books = _books;
    // Now, for a save when the reader closes (its ref is gone by then).
    final watch = _watch;
    final waiting = ref.read(watchLogProvider.future);
    final open = ref.read(bookOpenerProvider);
    final local = ref.read(localMediaProvider);
    // Read while the book downloads: a manga opens turning the right way,
    // not the other for a frame.
    final directions = ref
        .read(readingDirectionsProvider.future)
        .then<void>(
          (_) {},
          onError: (Object e) =>
              log.warning('reader', 'reading directions not read', e),
        );
    final item = await local.item(itemId);
    final document = await open(
      await local.book(itemId) ?? await books.source(item),
    );
    if (!ref.mounted) {
      await document.dispose();
      throw const NotReadable('a book closed while opening');
    }
    await directions;
    try {
      _typography = (await ref.read(readerPreferencesProvider.future))
          .typography;
    } on Object catch (e) {
      log.warning('reader', 'preferences not read', e);
    }
    // While the rest is read; the first layout waits for it.
    if (document.reflowable) unawaited(_fonts.load(_typography.fontFamily));
    // A new size or typeface: the pages are cut again.
    ref.listen(readerPreferencesProvider, (_, next) {
      final typography = next.value?.typography;
      if (typography == null || typography == _typography) return;
      _typography = typography;
      unawaited(_relayout());
    });
    var bookmarks = const <Bookmark>[];
    try {
      bookmarks = await _books.bookmarks(itemId);
    } on Object catch (e) {
      log.warning('reader', 'bookmarks not read', e);
    }
    var highlights = const <Highlight>[];
    var moved = const <Highlight>[];
    var annotations = false;
    if (document.selectable) {
      try {
        // As last found: the server is asked after the book opens.
        annotations = await books.highlightsKept();
        if (annotations) highlights = await books.highlights(itemId);
        final realignedOnes = realigned(highlights, document.textOf);
        moved = [
          for (final h in realignedOnes)
            if (!highlights.contains(h)) h,
        ];
        if (moved.isNotEmpty) {
          log.info(
            'reader',
            'highlights of $itemId moved back onto their words',
          );
          highlights = realignedOnes;
        }
      } on Object catch (e) {
        log.warning('reader', 'highlights not read', e);
      }
    }
    var contents = const <TocEntry>[];
    try {
      contents = await document.contents();
    } on Object catch (e) {
      log.warning('reader', 'contents not read', e);
    }
    if (!ref.mounted) {
      await document.dispose();
      throw const NotReadable('a book closed while opening');
    }
    final data = item.userData;
    final unsent = (await waiting).changes[itemId];
    // A place the server has not heard of yet is newer than its own; read
    // to the end opens at the start, as a book the server has as read.
    final read = unsent?.played ?? data?.played ?? false;
    _markedRead = data?.played ?? false;
    final fraction = read
        ? 0.0
        : fractionForPosition(
            unsent?.position ?? data?.playbackPositionTicks ?? 0,
            document.pageCount,
            item.runTimeTicks,
          );
    if (unsent != null) {
      log.info('reader', '"${item.name}": opened at a place not sent yet');
      unawaited(watch.sync());
    }
    // An EPUB has no pages yet: it opens there once laid out.
    if (document.reflowable) _openAt = fraction;
    final start = document.pageAt(fraction);
    log.info(
      'reader',
      document.reflowable
          ? '"${item.name}": EPUB, opened at ${(fraction * 100).round()} %'
          : '"${item.name}": ${document.pageCount} pages, '
                'opened at ${start + 1}',
    );
    final session = _session = ReaderSession(
      item: item,
      document: document,
      page: start,
      bookmarks: bookmarks,
      highlights: highlights,
      annotations: annotations,
      contents: contents,
    );
    // The book opens with this device's; what other devices saved comes
    // after, without keeping the book closed while the server answers.
    // Started once this build is done: an answer shown before would be
    // overwritten by the session it returns.
    unawaited(Future(() => ref.mounted ? _syncAnnotations(moved) : null));
    return session;
  }

  /// Counts the changes to the bookmarks and highlights: an answer from
  /// the server that a later change overtook is not shown (that one's
  /// will be, with both lists).
  int _annotationChanges = 0;

  /// Sends [changed] highlights (or nothing: only asks), and shows what
  /// the server had besides; offers highlights, or stops, as the server
  /// now says.
  Future<void> _syncAnnotations(List<Highlight> changed) async {
    final change = ++_annotationChanges;
    BookAnnotations? synced;
    try {
      synced = changed.isEmpty
          ? await _books.syncAnnotations(itemId)
          : await _books.updateHighlights(itemId, changed: changed);
    } on Failure catch (e) {
      log.warning('reader', 'annotations not synced', e);
    }
    final kept = await _books.highlightsKept();
    final session = _session;
    if (session == null || !ref.mounted) return;
    if (!kept) {
      if (session.annotations) {
        _set(session.copyWith(annotations: false, highlights: const []));
      }
      return;
    }
    if (!session.annotations && session.document.selectable) {
      // Found now: this device's, unless the server's came with the answer.
      final highlights = synced?.highlights ?? await _books.highlights(itemId);
      final now = _session;
      if (now == null || !ref.mounted) return;
      _set(
        now.copyWith(
          annotations: true,
          highlights: highlights,
          bookmarks: change == _annotationChanges ? synced?.bookmarks : null,
        ),
      );
      return;
    }
    _showSynced(change, synced);
  }

  /// Shows what a save or sync answered, unless a later change overtook
  /// it. The highlights only where they are offered.
  void _showSynced(int change, BookAnnotations? synced) {
    final session = _session;
    if (synced == null ||
        session == null ||
        !ref.mounted ||
        change != _annotationChanges) {
      return;
    }
    final bookmarks = listEquals(synced.bookmarks, session.bookmarks)
        ? null
        : synced.bookmarks;
    final highlights =
        !session.annotations ||
            listEquals(synced.highlights, session.highlights)
        ? null
        : synced.highlights;
    if (bookmarks == null && highlights == null) return;
    _set(session.copyWith(bookmarks: bookmarks, highlights: highlights));
  }

  /// Where a reflowable book opens, until its first layout.
  double? _openAt;

  /// The sheet size and type a reflowable book is laid out for.
  Size? _size;
  EdgeInsets _keepClear = EdgeInsets.zero;
  EpubTypography _typography = const EpubTypography();

  /// Lays a reflowable book (an EPUB) out in pages of [size], the sheet
  /// the screen shows, keeping the reader where they were: on the page
  /// that holds the first word they could see. The text stays out of
  /// [keepClear], at the sheet's edges.
  void layout(Size size, {EdgeInsets keepClear = EdgeInsets.zero}) {
    _size = size;
    _keepClear = keepClear;
    unawaited(_relayout());
  }

  /// Cuts the pages again, between frames (a long book takes a while):
  /// the old ones stay, and can be turned, until the new ones are ready.
  Future<void> _relayout() async {
    if (_size == null || _session == null) return;
    // Cut in a face not loaded yet, the pages would be cut again once it is.
    await _fonts.load(_typography.fontFamily);
    final size = _size;
    final document = _session?.document;
    if (document == null || size == null || !ref.mounted) return;
    var fraction = 0.0;
    final watch = Stopwatch()..start();
    final changed = await document.layoutGradually(
      size,
      _typography,
      keepClear: _keepClear,
      // Where the reader is now, maybe pages on from where the cut began.
      beforeChange: () => fraction =
          _openAt ??
          (document.pageCount > 0 ? document.fractionOf(_session!.page) : 0),
    );
    final session = _session;
    if (!changed || session == null || !ref.mounted) return;
    _openAt = null;
    log.debug(
      'reader',
      '${document.pageCount} pages of ${size.width.round()} × '
          '${size.height.round()}, ${_typography.fontSize} px type, cut in '
          '${watch.elapsedMilliseconds} ms',
    );
    _set(session.copyWith(page: document.pageAt(fraction)));
  }

  void _set(ReaderSession session) {
    _session = session;
    state = AsyncData(session);
  }

  /// Shows the page at [fraction] of the book (a line of the contents, a
  /// bookmark).
  void goToFraction(double fraction) {
    final session = _session;
    if (session == null) return;
    goTo(session.document.pageAt(fraction));
  }

  /// Follows the link at [at] on page [page] (the page shown unless said:
  /// with two side by side, the one tapped; [at] in the page's unit
  /// square), if there is one there; remembers where it was followed from
  /// ([ReaderSession.linkedFrom]). True when there was one.
  bool followLink(Offset at, {int? page}) {
    final session = _session;
    if (session == null) return false;
    final target = session.document.linkAt(page ?? session.page, at);
    if (target == null) return false;
    final from = session.document.fractionOf(session.page);
    _set(session.copyWith(linkedFrom: () => from));
    goToFraction(target);
    return true;
  }

  /// Back to where the last link was followed from.
  void returnFromLink() {
    final from = _session?.linkedFrom;
    if (from == null) return;
    _set(_session!.copyWith(linkedFrom: () => null));
    goToFraction(from);
  }

  /// Adds a bookmark on the page shown, or removes those on it. Kept on
  /// this device, and on the server when it has the Lighthouse plugin
  /// (see [BookRepository.updateBookmarks]).
  Future<void> toggleBookmark() async {
    final session = _session;
    if (session == null || session.pageCount == 0) return;
    if (session.bookmarked) {
      await removeBookmark(session.page);
      return;
    }
    final added = Bookmark.at(session.document.fractionOf(session.page));
    await _saveBookmarks(
      [...session.bookmarks, added]..sort(byPosition),
      added: [added],
    );
  }

  /// Removes the bookmarks on page [page]: one made on each of two
  /// devices is listed as one.
  Future<void> removeBookmark(int page) async {
    final session = _session;
    if (session == null) return;
    final document = session.document;
    bool on(Bookmark b) => document.pageAt(b.at) == page;
    await _saveBookmarks(
      [
        for (final b in session.bookmarks)
          if (!on(b)) b,
      ],
      removed: [
        for (final b in session.bookmarks)
          if (on(b)) b.id,
      ],
    );
  }

  /// Shows [bookmarks] at once, then saves [added] and [removed] (see
  /// [BookRepository.updateBookmarks]) and shows what the server had
  /// besides. A failure to save is only logged: the page stays marked
  /// while the book is open.
  Future<void> _saveBookmarks(
    List<Bookmark> bookmarks, {
    List<Bookmark> added = const [],
    List<String> removed = const [],
  }) async {
    final session = _session;
    if (session == null) return;
    final change = ++_annotationChanges;
    _set(session.copyWith(bookmarks: bookmarks));
    try {
      _showSynced(
        change,
        await _books.updateBookmarks(itemId, added: added, removed: removed),
      );
    } on Failure catch (e) {
      log.warning('reader', 'could not save the bookmarks', e);
    }
  }

  /// Highlights [range] of the book in [color]. A highlight of exactly
  /// that range takes the new colour. Kept on this device and sent to the
  /// server (see [BookRepository.updateHighlights]).
  Future<Highlight?> highlight(TextRange range, HighlightColor color) async {
    final session = _session;
    if (session == null ||
        !session.annotations ||
        range.isCollapsed ||
        !range.isValid) {
      return null;
    }
    final existing = session.highlights
        .where((h) => h.start == range.start && h.end == range.end)
        .firstOrNull;
    if (existing != null) return updateHighlight(existing, color: color);
    final added = Highlight(
      id: Highlight.newId(),
      start: range.start,
      end: range.end,
      color: color,
      text: session.document.textOf(range),
      created: DateTime.now(),
    );
    await _saveHighlights(
      [...session.highlights, added]..sort(byPlace),
      changed: [added],
    );
    return added;
  }

  /// [highlight] as the reader has it now: the screen may hold an older
  /// copy (another device's change came in since).
  Highlight _current(ReaderSession session, Highlight highlight) =>
      session.highlights.where((h) => h.id == highlight.id).firstOrNull ??
      highlight;

  /// Gives [highlight] another colour or note.
  Future<Highlight?> updateHighlight(
    Highlight highlight, {
    HighlightColor? color,
    String? note,
  }) async {
    final session = _session;
    if (session == null) return null;
    final updated = _current(
      session,
      highlight,
    ).copyWith(color: color, note: note?.trim());
    await _saveHighlights(
      [for (final h in session.highlights) h.id == highlight.id ? updated : h],
      changed: [updated],
    );
    return updated;
  }

  Future<void> removeHighlight(Highlight highlight) async {
    final session = _session;
    if (session == null) return;
    await _saveHighlights(
      [
        for (final h in session.highlights)
          if (h.id != highlight.id) h,
      ],
      removed: [highlight.id],
    );
    await _deleteVoice(_current(session, highlight).voice);
  }

  /// Gives [highlight] the voice note just recorded in [file] (in the voice
  /// notes' folder), [length] long; one it had is deleted.
  Future<Highlight?> attachVoice(
    Highlight highlight,
    String file,
    Duration length,
  ) async {
    final old = highlight.voice;
    final updated = await updateHighlightVoice(highlight, file, length);
    if (old.isNotEmpty && old != file) await _deleteVoice(old);
    return updated;
  }

  Future<Highlight?> updateHighlightVoice(
    Highlight highlight,
    String file,
    Duration length,
  ) async {
    final session = _session;
    if (session == null) return null;
    final updated = _current(
      session,
      highlight,
    ).copyWith(voice: file, voiceLength: length);
    await _saveHighlights(
      [for (final h in session.highlights) h.id == highlight.id ? updated : h],
      changed: [updated],
    );
    return updated;
  }

  /// Takes [highlight]'s voice note off, and deletes its file.
  Future<void> removeVoice(Highlight highlight) async {
    if (!highlight.hasVoice) return;
    await updateHighlightVoice(highlight, '', Duration.zero);
    await _deleteVoice(highlight.voice);
  }

  Future<void> _deleteVoice(String name) async {
    if (name.isEmpty) return;
    try {
      await ref.read(voiceNoteRemoverProvider)(name);
    } on Object catch (e) {
      log.warning('reader', 'could not delete a voice note', e);
    }
  }

  /// Shows [highlights] at once, then saves [changed] and [removed] (see
  /// [BookRepository.updateHighlights]) and shows what the server had
  /// besides. A failure to save is only logged, as for bookmarks.
  Future<void> _saveHighlights(
    List<Highlight> highlights, {
    List<Highlight> changed = const [],
    List<String> removed = const [],
  }) async {
    final session = _session;
    if (session == null) return;
    final change = ++_annotationChanges;
    _set(session.copyWith(highlights: highlights));
    try {
      _showSynced(
        change,
        await _books.updateHighlights(
          itemId,
          changed: changed,
          removed: removed,
        ),
      );
    } on Failure catch (e) {
      log.warning('reader', 'could not save the highlights', e);
    }
  }

  /// Shows [page] (0-based, clamped to the book). [through]: the last page
  /// shown with it, when there are two side by side; reaching the book's
  /// last page that way marks it read too.
  void goTo(int page, {int? through}) {
    final session = _session;
    if (session == null) return;
    final target = page.clamp(0, session.pageCount - 1);
    if (target == session.page) return;
    final linkedFrom = session.linkedFrom;
    _set(
      session.copyWith(
        page: target,
        // Back on the page the link was followed from: done with it.
        linkedFrom:
            linkedFrom != null && session.document.pageAt(linkedFrom) == target
            ? () => null
            : null,
      ),
    );
    _unsaved = (
      position: positionForFraction(
        session.document.fractionOf(target),
        session.pageCount,
        session.item.runTimeTicks,
      ),
      last: math.max(target, through ?? target) >= session.pageCount - 1,
    );
    _saveTimer?.cancel();
    _saveTimer = Timer(saveDelay, () => unawaited(_save()));
  }

  void next() => goTo((_session?.page ?? 0) + 1);
  void previous() => goTo((_session?.page ?? 0) - 1);

  /// Saves the place now. The screen awaits this when leaving, so the page
  /// it returns to shows the new progress.
  Future<void> close() async {
    _saveTimer?.cancel();
    await _save();
    if (ref.mounted) ref.read(watchStateProvider.notifier).changed();
  }

  Future<void> _save() async {
    final unsaved = _unsaved;
    if (unsaved == null) return;
    _unsaved = null;
    final markRead = unsaved.last && !_markedRead;
    if (!_watch.away) {
      try {
        await _books.savePosition(itemId, unsaved.position);
        // Read only once the server says so: a failure tries again.
        if (markRead) {
          await _books.setRead(itemId, read: true);
          _markedRead = true;
        }
        // The server is there: this book's older place is moot.
        _watch.settled(itemId);
        return;
      } on Failure catch (e) {
        log.warning('reader', 'could not save the place; kept for later', e);
      }
    }
    await _watch.keep(
      itemId,
      WatchChange(
        at: DateTime.now(),
        position: unsaved.position,
        played: markRead ? true : null,
      ),
    );
  }

  void _release() {
    _saveTimer?.cancel();
    final document = _session?.document;
    // Left without close() (the window): still save, then let go.
    unawaited(() async {
      await _save();
      await document?.dispose();
    }());
  }
}
