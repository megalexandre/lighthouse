import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/failure.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/l10n.dart';
import '../../../streaming/domain/quality_choice.dart';

/// A choice in a [SettingsMenu] page: [value] (null: "off"), its label and
/// an optional detail ("SRT", "Forced").
typedef MenuChoice<T> = ({T value, String label, String? detail, Key key});

/// What the menu shows.
enum SettingsPage { root, audio, subtitles, quality, speed }

/// The player's settings panel (the design system's SettingsMenu): Audio,
/// Subtitles, Quality and Speed, each opening a page of single choices that
/// takes the panel's place ("‹ Subtitles" leads back). The chosen one has a
/// check in `osd-accent`. Choosing closes the panel. A page higher than the
/// room there is scrolls, under its title.
class SettingsMenu extends StatefulWidget {
  const SettingsMenu({
    super.key,
    required this.audio,
    required this.selectedAudio,
    required this.onAudio,
    required this.subtitles,
    required this.selectedSubtitle,
    required this.onSubtitle,
    required this.qualities,
    required this.selectedQuality,
    required this.onQuality,
    required this.rate,
    required this.onRate,
    required this.onClose,
    this.playMethod,
    this.initialPage = SettingsPage.root,
  });

  static const width = 280.0;
  static const audioRow = Key('player.audio');
  static const subtitlesRow = Key('player.settings.subtitles');
  static const qualityRow = Key('player.settings.quality');
  static const speedRow = Key('player.settings.speed');
  static const playMethodRow = Key('player.settings.playMethod');
  static const backRow = Key('player.settings.back');
  static Key qualityItem(QualityChoice choice) => ValueKey(choice);
  static Key speedItem(double rate) => Key('player.speed.$rate');

  /// The speeds offered.
  static const rates = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

  final List<MenuChoice<int>> audio;
  final int? selectedAudio;
  final void Function(int index) onAudio;

  /// The first choice is usually "Off" (value null).
  final List<MenuChoice<int?>> subtitles;
  final int? selectedSubtitle;
  final void Function(int? index) onSubtitle;

  /// Empty: no such row. The detail of the selected one goes in the row too.
  final List<MenuChoice<QualityChoice>> qualities;
  final QualityChoice selectedQuality;
  final void Function(QualityChoice choice) onQuality;

  final double rate;
  final void Function(double rate) onRate;
  final VoidCallback onClose;
  final SettingsPage initialPage;

  /// How the stream comes ("Transcoding"), shown under the choices; null:
  /// not shown.
  final String? playMethod;

  @override
  State<SettingsMenu> createState() => SettingsMenuState();
}

/// "Normal", "1.5×" (with the language's decimal mark: "1,5×").
String rateLabel(double rate, AppLocalizations l10n) => rate == 1
    ? l10n.speedNormal
    : '${NumberFormat('0.##', l10n.localeName).format(rate)}×';

class SettingsMenuState extends State<SettingsMenu> {
  late SettingsPage _page = widget.initialPage;

  /// The page the top one was left for: back on top, its row has the
  /// focus again.
  SettingsPage? _left;

  SettingsPage get page => _page;

  /// On the chosen row of the page.
  final _chosen = GlobalKey();

  @override
  void initState() {
    super.initState();
    _showChosen();
  }

  void _open(SettingsPage page) {
    setState(() {
      if (page == SettingsPage.root) _left = _page;
      _page = page;
    });
    _showChosen();
  }

  /// A long page opens with the chosen row in sight.
  void _showChosen() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final row = _chosen.currentContext;
    if (row != null) Scrollable.ensureVisible(row, alignment: 0.5);
  });

  /// [rows], as high as they are, up to the room there is.
  Widget _scrolling(List<Widget> rows) => Flexible(
    child: SingleChildScrollView(
      // Each page from its top.
      key: ValueKey(_page),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: rows,
      ),
    ),
  );

  /// Esc: one level up. False when already at the top (the caller closes).
  bool back() {
    if (_page == SettingsPage.root) return false;
    _open(SettingsPage.root);
    return true;
  }

  /// Which of the top page's rows has the focus: the one last opened, or
  /// the first.
  SettingsPage get _focusedRow =>
      _left ??
      (widget.audio.length > 1
          ? SettingsPage.audio
          : widget.subtitles.length > 1
          ? SettingsPage.subtitles
          : widget.qualities.isNotEmpty
          ? SettingsPage.quality
          : SettingsPage.speed);

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      width: SettingsMenu.width,
      padding: EdgeInsets.symmetric(vertical: tokens.space(2)),
      decoration: BoxDecoration(
        color: tokens.osdSurface,
        borderRadius: BorderRadius.circular(tokens.radiusLg),
        boxShadow: tokens.shadowMenu,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: switch (_page) {
            SettingsPage.root => [_scrolling(_root())],
            SettingsPage.audio => _choices<int>(
              context.l10n.audio,
              widget.audio,
              widget.selectedAudio ?? -1,
              widget.onAudio,
            ),
            SettingsPage.subtitles => _choices(
              context.l10n.subtitles,
              widget.subtitles,
              widget.selectedSubtitle,
              widget.onSubtitle,
            ),
            SettingsPage.quality => _choices(
              context.l10n.quality,
              widget.qualities,
              widget.selectedQuality,
              widget.onQuality,
            ),
            SettingsPage.speed => _choices(
              context.l10n.speed,
              [
                for (final r in SettingsMenu.rates)
                  (
                    value: r,
                    label: rateLabel(r, context.l10n),
                    detail: null,
                    key: SettingsMenu.speedItem(r),
                  ),
              ],
              widget.rate,
              widget.onRate,
            ),
          },
        ),
      ),
    );
  }

  String _labelOf<T>(List<MenuChoice<T>> choices, T selected) =>
      choices.where((c) => c.value == selected).firstOrNull?.label ?? '';

  /// "Automatic · 6 Mbps", "Maximum".
  String get _qualityNow {
    final now = widget.qualities
        .where((c) => c.value == widget.selectedQuality)
        .firstOrNull;
    return [?now?.label, ?now?.detail].join(' · ');
  }

  List<Widget> _root() => [
    if (widget.audio.length > 1)
      _Row(
        key: SettingsMenu.audioRow,
        label: context.l10n.audio,
        value: _labelOf(widget.audio, widget.selectedAudio),
        autofocus: _focusedRow == SettingsPage.audio,
        onTap: () => _open(SettingsPage.audio),
      ),
    if (widget.subtitles.length > 1)
      _Row(
        key: SettingsMenu.subtitlesRow,
        label: context.l10n.subtitles,
        value: _labelOf(widget.subtitles, widget.selectedSubtitle),
        autofocus: _focusedRow == SettingsPage.subtitles,
        onTap: () => _open(SettingsPage.subtitles),
      ),
    if (widget.qualities.isNotEmpty)
      _Row(
        key: SettingsMenu.qualityRow,
        label: context.l10n.quality,
        value: _qualityNow,
        autofocus: _focusedRow == SettingsPage.quality,
        onTap: () => _open(SettingsPage.quality),
      ),
    _Row(
      key: SettingsMenu.speedRow,
      label: context.l10n.speed,
      value: rateLabel(widget.rate, context.l10n),
      autofocus: _focusedRow == SettingsPage.speed,
      onTap: () => _open(SettingsPage.speed),
    ),
    if (widget.playMethod case final String method) ...[
      Divider(height: 1, color: context.tokens.osdHover),
      _Row(
        key: SettingsMenu.playMethodRow,
        label: context.l10n.playMethod,
        value: method,
        chevron: false,
      ),
    ],
  ];

  List<Widget> _choices<T>(
    String title,
    List<MenuChoice<T>> choices,
    T selected,
    void Function(T) onChoose,
  ) {
    final tokens = context.tokens;
    return [
      _Row(
        key: SettingsMenu.backRow,
        label: title,
        leading: Icon(Icons.chevron_left, size: 20, color: tokens.osdInk),
        chevron: false,
        onTap: () => _open(SettingsPage.root),
      ),
      Divider(height: 1, color: tokens.osdHover),
      SizedBox(height: tokens.space(1)),
      _scrolling([
        for (final c in choices)
          KeyedSubtree(
            key: c.value == selected ? _chosen : null,
            child: _Row(
              key: c.key,
              label: c.label,
              value: c.detail,
              chevron: false,
              selected: c.value == selected,
              autofocus: c.value == selected,
              leading: SizedBox(
                width: 20,
                child: c.value == selected
                    ? Icon(Icons.check, size: 20, color: tokens.osdAccent)
                    : null,
              ),
              onTap: () {
                onChoose(c.value);
                widget.onClose();
              },
            ),
          ),
      ]),
    ];
  }
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.label,
    this.onTap,
    this.value,
    this.leading,
    this.chevron = true,
    this.selected = false,
    this.autofocus = false,
  });

  final String label;
  final String? value;
  final Widget? leading;
  final bool chevron;
  final bool selected;
  final bool autofocus;

  /// Null: a row that only tells (how the stream comes).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return InkWell(
      autofocus: autofocus,
      onTap: onTap,
      hoverColor: tokens.osdHover,
      focusColor: tokens.osdHover,
      highlightColor: tokens.osdHover,
      splashColor: Colors.transparent,
      child: SizedBox(
        height: 44,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: tokens.space(4)),
          child: Row(
            children: [
              if (leading != null) ...[
                leading!,
                SizedBox(width: tokens.space(3)),
              ],
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: selected ? tokens.osdAccent : tokens.osdInk,
                  ),
                ),
              ),
              if (value case final String v when v.isNotEmpty)
                Flexible(
                  child: Text(
                    v,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.osdInkMuted,
                    ),
                  ),
                ),
              if (chevron) ...[
                SizedBox(width: tokens.space(1)),
                Icon(Icons.chevron_right, size: 20, color: tokens.osdInk),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Closes [menu] on a click outside it: put it above everything else,
/// under the panel.
class MenuBarrier extends StatelessWidget {
  const MenuBarrier({super.key, required this.onDismiss});

  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onDismiss,
    onSecondaryTap: onDismiss,
    child: const SizedBox.expand(),
  );
}

/// Waits for [future]; on failure says so in a snack bar: the failure's
/// own message, or [fallback]. (A track that needs a new stream can fail,
/// the server gone: the old one keeps playing.)
void reportFailure(BuildContext context, Future<void> future, String fallback) {
  // Taken now: the menu may be gone when the future fails.
  final messenger = ScaffoldMessenger.maybeOf(context);
  final l10n = context.l10n;
  unawaited(
    future.catchError((Object e) {
      messenger?.showSnackBar(
        SnackBar(content: Text(e is Failure ? e.describe(l10n) : fallback)),
      );
    }),
  );
}
