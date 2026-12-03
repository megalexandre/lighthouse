import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Color, TextRange;

/// The colours a passage can be highlighted in.
enum HighlightColor {
  yellow(Color(0xFFFBC02D)),
  red(Color(0xFFE53935)),
  blue(Color(0xFF1E88E5));

  const HighlightColor(this.color);

  /// The swatch, at full strength (the menu's dots, the list).
  final Color color;

  /// What is drawn under the text: light enough to read the ink through,
  /// on any paper.
  Color get fill => color.withValues(alpha: 0.38);
}

/// A passage the user highlighted, with an optional [note]. [start] and
/// [end] count characters of the book as [EpubBook.offsetOf] does, which do
/// not change with the window or the type, so a highlight stays on its
/// words whatever the pages. Kept on this device, and on the server when it
/// has the Lighthouse plugin (see [mergedHighlights]).
@immutable
class Highlight {
  const Highlight({
    required this.id,
    required this.start,
    required this.end,
    required this.color,
    required this.text,
    required this.created,
    this.note = '',
    this.voice = '',
    this.voiceLength = Duration.zero,
    DateTime? updated,
    this.deleted = false,
  }) : updated = updated ?? created;

  /// The same highlight on every device: what [mergedHighlights] matches.
  /// Empty only in one read from an older app's file, until it is given
  /// one ([withId]).
  final String id;

  final int start;
  final int end;
  final HighlightColor color;

  /// The words highlighted, kept to list them without the book laid out.
  final String text;
  final String note;
  final DateTime created;

  /// The voice note's file, in the voice notes' folder
  /// (voiceNotesDirectoryProvider); empty when there is none.
  final String voice;
  final Duration voiceLength;

  /// When it last changed: of two devices' versions, the later wins.
  final DateTime updated;

  /// Removed, but kept so that the removal reaches the other devices
  /// (without it, a device that still has it would bring it back).
  final bool deleted;

  /// A new, random [id].
  static String newId() {
    final random = Random.secure();
    return [
      for (var i = 0; i < 16; i++)
        random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
  }

  bool get hasVoice => voice.isNotEmpty;

  TextRange get range => TextRange(start: start, end: end);

  /// Whether it covers the character at [offset].
  bool covers(int offset) => offset >= start && offset < end;

  /// The same, [by] characters further on (back, when negative).
  Highlight moved(int by) => Highlight(
    id: id,
    start: start + by,
    end: end + by,
    color: color,
    text: text,
    created: created,
    note: note,
    voice: voice,
    voiceLength: voiceLength,
    updated: updated,
    deleted: deleted,
  );

  /// [voice] '' takes the voice note off.
  Highlight copyWith({
    HighlightColor? color,
    String? note,
    String? voice,
    Duration? voiceLength,
    DateTime? updated,
    bool? deleted,
  }) => Highlight(
    id: id,
    start: start,
    end: end,
    color: color ?? this.color,
    text: text,
    created: created,
    note: note ?? this.note,
    voice: voice ?? this.voice,
    voiceLength: voice == '' ? Duration.zero : voiceLength ?? this.voiceLength,
    updated: updated ?? this.updated,
    deleted: deleted ?? this.deleted,
  );

  /// The same, with an [id] when it had none.
  Highlight withId() => id.isNotEmpty
      ? this
      : Highlight(
          id: newId(),
          start: start,
          end: end,
          color: color,
          text: text,
          created: created,
          note: note,
          voice: voice,
          voiceLength: voiceLength,
          updated: updated,
          deleted: deleted,
        );

  /// The mark left when it is removed at [when]: its words and note go
  /// (the user took them away), the id stays, so the removal reaches the
  /// other devices.
  Highlight removedAt(DateTime when) => Highlight(
    id: id,
    start: start,
    end: end,
    color: color,
    text: '',
    created: created,
    updated: when,
    deleted: true,
  );

  /// [voice]: with the voice note's file. Off for the server: the files
  /// stay on this device, and another would have nothing to play.
  Map<String, Object> toJson({bool voice = true}) => {
    'id': id,
    'start': start,
    'end': end,
    'color': color.name,
    'text': text,
    if (note.isNotEmpty) 'note': note,
    if (voice && hasVoice) 'voice': this.voice,
    if (voice && hasVoice) 'voiceMs': voiceLength.inMilliseconds,
    'created': created.toUtc().toIso8601String(),
    'updated': updated.toUtc().toIso8601String(),
    if (deleted) 'deleted': true,
  };

  /// Null for an entry that makes no sense (an edited file, an older app).
  static Highlight? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final start = json['start'];
    final end = json['end'];
    final color = HighlightColor.values.asNameMap()[json['color']];
    final voice = json['voice'];
    final voiceMs = json['voiceMs'];
    final id = json['id'];
    if (start is! int || end is! int || start < 0 || end <= start) {
      return null;
    }
    // Another device's entry may be anything: a wrong type is no date.
    DateTime? date(String key) =>
        json[key] is String ? DateTime.tryParse(json[key] as String) : null;
    final created =
        date('created') ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    return Highlight(
      // Ids come from other devices too: letters, digits, '-' and '_' only.
      id: id is String && RegExp(r'^[\w-]{1,64}$').hasMatch(id) ? id : '',
      start: start,
      end: end,
      color: color ?? HighlightColor.yellow,
      text: json['text'] is String ? json['text'] as String : '',
      note: json['note'] is String ? json['note'] as String : '',
      // Only a bare file name: never a path out of the notes' folder.
      voice: voice is String && RegExp(r'^\w[\w.-]*$').hasMatch(voice)
          ? voice
          : '',
      voiceLength: Duration(milliseconds: voiceMs is int ? voiceMs : 0),
      created: created,
      updated: date('updated'),
      deleted: json['deleted'] == true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Highlight &&
      other.id == id &&
      other.start == start &&
      other.end == end &&
      other.color == color &&
      other.text == text &&
      other.note == note &&
      other.created == created &&
      other.voice == voice &&
      other.voiceLength == voiceLength &&
      other.updated == updated &&
      other.deleted == deleted;

  @override
  int get hashCode => Object.hash(
    id,
    start,
    end,
    color,
    text,
    note,
    created,
    voice,
    voiceLength,
    updated,
    deleted,
  );
}

/// One list of highlights from this device's ([local]) and the server's
/// ([remote]), matched by id: of two versions of one, the later
/// [Highlight.updated] wins (on a tie, a removal). Removed ones stay, as
/// removed, so the removal reaches every device. The voice notes are this
/// device's: the server has none, so each keeps [local]'s.
List<Highlight> mergedHighlights(
  List<Highlight> local,
  List<Highlight> remote,
) {
  final mine = {for (final h in local) h.id: h};
  final byId = {...mine};
  for (final theirs in remote) {
    final ours = byId[theirs.id];
    final Highlight winner;
    if (ours == null ||
        theirs.updated.isAfter(ours.updated) ||
        (theirs.updated == ours.updated && theirs.deleted && !ours.deleted)) {
      winner = theirs;
    } else {
      winner = ours;
    }
    final voiced = mine[theirs.id];
    byId[theirs.id] = voiced == null
        ? winner.copyWith(voice: '')
        : winner.copyWith(voice: voiced.voice, voiceLength: voiced.voiceLength);
  }
  return byId.values.toList()..sort(byPlace);
}

/// The book's order; one id before another at the same place, so that two
/// devices list the same highlights alike.
int byPlace(Highlight a, Highlight b) {
  final place = a.start.compareTo(b.start);
  return place != 0 ? place : a.id.compareTo(b.id);
}

/// [highlights] put back on their words where the book's characters moved
/// under them: a newer reader may count more before them (a cover page
/// that was missed). [textOf] reads the book; each highlight's words are
/// looked for up to [reach] characters either way, nearest first. One
/// already on its words, or whose words are not found near, stays.
List<Highlight> realigned(
  List<Highlight> highlights,
  String Function(TextRange range) textOf, {
  int reach = 8,
}) => [
  for (final h in highlights)
    if (h.text.isEmpty || textOf(h.range) == h.text)
      h
    else
      [
                for (var d = 1; d <= reach; d++) ...[d, -d],
              ]
              .where((d) => h.start + d >= 0)
              .map(h.moved)
              .where((m) => textOf(m.range) == h.text)
              .firstOrNull ??
          h,
];
