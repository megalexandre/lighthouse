import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../api/models/base_item_dto.dart';
import '../../../core/log.dart';
import '../../../l10n/l10n.dart';
import '../../downloads/application/downloads_providers.dart';
import '../../library/data/library_repository.dart';
import '../../library/presentation/library_picture.dart';
import '../../settings/presentation/settings_screen.dart';
import '../data/highlight.dart';
import '../data/quote_sharer.dart';
import '../data/reader_fonts.dart';
import 'quote_card.dart';

/// Makes a quote card of [quote], from [item], to share or save: picks its
/// shape and look, shows it, and sends it out (see [QuoteSharer]).
Future<void> showShareQuote(
  BuildContext context, {
  required String quote,
  required BaseItemDto item,
  String note = '',
  HighlightColor color = HighlightColor.yellow,
}) {
  final dialog = ShareQuoteDialog(
    quote: quote,
    item: item,
    note: note,
    color: color,
  );
  final narrow = MediaQuery.sizeOf(context).width < ShareQuoteDialog.wide;
  return showDialog<void>(
    context: context,
    builder: (_) => narrow
        ? Dialog.fullscreen(child: dialog)
        : Dialog(
            clipBehavior: Clip.antiAlias,
            insetPadding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000, maxHeight: 680),
              child: dialog,
            ),
          ),
  );
}

class ShareQuoteDialog extends ConsumerStatefulWidget {
  const ShareQuoteDialog({
    super.key,
    required this.quote,
    required this.item,
    this.note = '',
    this.color = HighlightColor.yellow,
  });

  final String quote;
  final BaseItemDto item;

  /// The highlight's note; empty for a passage without one.
  final String note;
  final HighlightColor color;

  /// From this width on, the card and its choices sit side by side in a
  /// dialog; below it (a phone), one over the other, on the whole screen.
  static const wide = 720.0;

  static const card = Key('shareQuote.card');
  static Key formatChoice(QuoteFormat format) =>
      Key('shareQuote.format.${format.name}');
  static Key styleChoice(QuoteStyle style) =>
      Key('shareQuote.style.${style.name}');
  static const noteSwitch = Key('shareQuote.note');
  static const brandSwitch = Key('shareQuote.brand');
  static const copyButton = Key('shareQuote.copy');
  static const sendButton = Key('shareQuote.send');

  @override
  ConsumerState<ShareQuoteDialog> createState() => _ShareQuoteDialogState();
}

class _ShareQuoteDialogState extends ConsumerState<ShareQuoteDialog> {
  final _boundary = GlobalKey();
  var _format = QuoteFormat.square;
  var _style = QuoteStyle.paper;
  late var _withNote = widget.note.trim().isNotEmpty;
  var _brand = true;
  ui.Image? _cover;
  var _busy = false;

  List<String> get _authors => [
    for (final p in widget.item.people)
      if (p.type == 'Author') p.name,
  ];

  String get _title => widget.item.name;

  @override
  void initState() {
    super.initState();
    // The card's serif is loaded when a book asks for it: a book in
    // another face has not.
    unawaited(
      ref.read(readerFontsProvider).load('Literata').then((_) {
        if (mounted) setState(() {});
      }),
    );
    unawaited(_loadCover());
  }

  @override
  void dispose() {
    _cover?.dispose();
    super.dispose();
  }

  /// The cover, small: the thumbnail in the card's corner (48 × 72 at
  /// twice the size) and the colour of the Cover look.
  Future<void> _loadCover() async {
    final url = ref
        .read(libraryRepositoryProvider)
        .imageUrl(widget.item, maxWidth: 160);
    if (url == null) return;
    final done = Completer<ui.Image?>();
    final stream = pictureAt(
      url,
      ref.read(downloadStoreProvider),
    ).resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        if (!done.isCompleted) done.complete(info.image.clone());
        info.dispose();
        stream.removeListener(listener);
      },
      onError: (e, _) {
        log.warning('reader', 'no cover for the quote card', e);
        if (!done.isCompleted) done.complete(null);
        stream.removeListener(listener);
      },
    );
    stream.addListener(listener);
    final image = await done.future;
    if (image == null) return;
    await measureCoverTint(image);
    if (!mounted) return image.dispose();
    setState(() => _cover = image);
  }

  QuoteCard get _card => QuoteCard(
    key: ShareQuoteDialog.card,
    quote: widget.quote,
    title: _title,
    authors: _authors,
    note: _withNote ? widget.note : '',
    format: _format,
    style: _style,
    color: widget.color,
    cover: _cover,
    brand: _brand,
  );

  Future<void> _copy() async {
    await Clipboard.setData(
      ClipboardData(text: quoteText(widget.quote, _title, _authors)),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.l10n.textCopied)));
  }

  /// The card as a PNG, 1080 pixels wide.
  Future<Uint8List?> _png() async {
    final boundary = _boundary.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) return null;
    final image = await boundary.toImage(pixelRatio: 1080 / QuoteCard.width);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data?.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<void> _send() async {
    if (_busy) return;
    setState(() => _busy = true);
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final openFolder = ref.read(folderOpenerProvider);
    String? folder;
    try {
      final png = await _png();
      if (png == null) throw StateError('the card is not laid out');
      folder = await ref
          .read(quoteSharerProvider)
          .send(
            png: png,
            name: quoteFileName(_title, DateTime.now()),
            text: quoteText(widget.quote, _title, _authors),
          );
    } on Object catch (e) {
      log.warning('reader', 'quote card not sent', e);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.quoteFailed)));
      if (mounted) setState(() => _busy = false);
      return;
    }
    if (navigator.mounted) navigator.pop();
    if (folder case final folder?) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(l10n.quoteSaved(folder)),
            action: SnackBarAction(
              label: l10n.quoteOpenFolder,
              onPressed: () => unawaited(openFolder(folder)),
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final saves = ref.watch(quoteSharerProvider).kind == QuoteShareKind.save;
    final sendLabel = saves ? l10n.quoteSave : l10n.quoteShare;
    final sendIcon = saves ? Icons.download_outlined : Icons.share_outlined;
    final narrow = MediaQuery.sizeOf(context).width < ShareQuoteDialog.wide;

    final preview = ColoredBox(
      color: theme.colorScheme.surfaceContainerLowest,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: FittedBox(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                boxShadow: [
                  BoxShadow(
                    color: Color(0x66000000),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              // The image is the same whatever the reader's text scale.
              child: MediaQuery.withNoTextScaling(
                child: RepaintBoundary(key: _boundary, child: _card),
              ),
            ),
          ),
        ),
      ),
    );

    final choices = _Choices(
      format: _format,
      style: _style,
      compact: narrow,
      withNote: widget.note.trim().isEmpty ? null : _withNote,
      brand: _brand,
      onFormat: (f) => setState(() => _format = f),
      onStyle: (s) => setState(() => _style = s),
      onNote: (on) => setState(() => _withNote = on),
      onBrand: (on) => setState(() => _brand = on),
    );

    final send = FilledButton.icon(
      key: ShareQuoteDialog.sendButton,
      onPressed: _busy ? null : () => unawaited(_send()),
      icon: Icon(sendIcon),
      label: Text(sendLabel),
    );

    if (narrow) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: l10n.close,
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(l10n.shareQuoteTitle),
          actions: [
            IconButton(
              key: ShareQuoteDialog.copyButton,
              tooltip: l10n.quoteCopyText,
              icon: const Icon(Icons.copy_outlined),
              onPressed: () => unawaited(_copy()),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: preview),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    choices,
                    const SizedBox(height: 12),
                    SizedBox(height: 52, child: send),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.shareQuoteTitle,
                  style: theme.textTheme.titleLarge,
                ),
              ),
              IconButton(
                tooltip: l10n.close,
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: preview,
                  ),
                ),
                const SizedBox(width: 24),
                SizedBox(
                  width: 320,
                  child: SingleChildScrollView(child: choices),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.quoteImageSize(
                    '1080 × ${(_format.size.height * 2).round()}',
                  ),
                  style: theme.textTheme.bodySmall,
                ),
              ),
              OutlinedButton.icon(
                key: ShareQuoteDialog.copyButton,
                onPressed: () => unawaited(_copy()),
                icon: const Icon(Icons.copy_outlined),
                label: Text(l10n.quoteCopyText),
              ),
              const SizedBox(width: 8),
              send,
            ],
          ),
        ),
      ],
    );
  }
}

/// The card's shape and look, and what goes on it.
class _Choices extends StatelessWidget {
  const _Choices({
    required this.format,
    required this.style,
    required this.compact,
    required this.withNote,
    required this.brand,
    required this.onFormat,
    required this.onStyle,
    required this.onNote,
    required this.onBrand,
  });

  final QuoteFormat format;
  final QuoteStyle style;

  /// A phone: the looks in one row, the headings left out.
  final bool compact;

  /// Null: the passage has no note to include.
  final bool? withNote;
  final bool brand;
  final ValueChanged<QuoteFormat> onFormat;
  final ValueChanged<QuoteStyle> onStyle;
  final ValueChanged<bool> onNote;
  final ValueChanged<bool> onBrand;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(text.toUpperCase(), style: theme.textTheme.labelSmall),
    );
    String styleName(QuoteStyle s) => switch (s) {
      QuoteStyle.paper => l10n.quoteStylePaper,
      QuoteStyle.night => l10n.quoteStyleNight,
      QuoteStyle.marker => l10n.quoteStyleMarker,
      QuoteStyle.cover => l10n.quoteStyleCover,
    };
    final styles = [
      for (final s in QuoteStyle.values)
        _StyleChoice(
          key: ShareQuoteDialog.styleChoice(s),
          style: s,
          label: styleName(s),
          chosen: s == style,
          compact: compact,
          onTap: () => onStyle(s),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!compact) heading(l10n.quoteFormat),
        SegmentedButton<QuoteFormat>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: QuoteFormat.square,
              label: Text(
                l10n.quoteSquare,
                key: ShareQuoteDialog.formatChoice(QuoteFormat.square),
              ),
              icon: const Icon(Icons.crop_square),
            ),
            ButtonSegment(
              value: QuoteFormat.story,
              label: Text(
                l10n.quoteStory,
                key: ShareQuoteDialog.formatChoice(QuoteFormat.story),
              ),
              icon: const Icon(Icons.crop_portrait),
            ),
          ],
          selected: {format},
          onSelectionChanged: (s) => onFormat(s.single),
        ),
        SizedBox(height: compact ? 12 : 24),
        if (!compact) heading(l10n.quoteStyle),
        GridView.count(
          crossAxisCount: compact ? 4 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: compact ? 1.3 : 2.7,
          children: styles,
        ),
        SizedBox(height: compact ? 4 : 16),
        if (withNote case final on?)
          SwitchListTile(
            key: ShareQuoteDialog.noteSwitch,
            contentPadding: EdgeInsets.zero,
            dense: compact,
            title: Text(l10n.quoteIncludeNote),
            value: on,
            onChanged: onNote,
          ),
        SwitchListTile(
          key: ShareQuoteDialog.brandSwitch,
          contentPadding: EdgeInsets.zero,
          dense: compact,
          title: Text(l10n.quoteShowBrand),
          value: brand,
          onChanged: onBrand,
        ),
      ],
    );
  }
}

/// One look: a swatch of its paper and ink, and its name.
class _StyleChoice extends StatelessWidget {
  const _StyleChoice({
    super.key,
    required this.style,
    required this.label,
    required this.chosen,
    required this.compact,
    required this.onTap,
  });

  final QuoteStyle style;
  final String label;
  final bool chosen;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final swatch = Container(
      width: compact ? 28 : 32,
      height: compact ? 28 : 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Text(
        'Aa',
        style: TextStyle(
          fontFamily: 'Literata',
          fontWeight: FontWeight.w700,
          fontSize: compact ? 13 : 15,
          color: style.ink,
        ),
      ),
    );
    final name = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: compact ? theme.textTheme.labelSmall : theme.textTheme.bodyMedium,
    );
    return Semantics(
      button: true,
      selected: chosen,
      child: Material(
        color: theme.colorScheme.surfaceContainerHighest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: chosen ? theme.colorScheme.primary : Colors.transparent,
            width: 2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: compact
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [swatch, const SizedBox(height: 4), name],
                  )
                : Row(
                    children: [
                      swatch,
                      const SizedBox(width: 10),
                      Expanded(child: name),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
