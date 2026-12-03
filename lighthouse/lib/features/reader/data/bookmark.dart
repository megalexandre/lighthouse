import 'package:flutter/foundation.dart';

import 'annotation.dart';

/// A page the user marked, by its place in the book ([at], from 0 to 1, as
/// [BookDocument.fractionOf] tells a page's place), which does not change
/// with the window or the type. Kept on this device, and on the server
/// when it has the Lighthouse plugin (see [mergedBookmarks]).
@immutable
class Bookmark {
  const Bookmark({
    required this.id,
    required this.at,
    required this.updated,
    this.deleted = false,
  });

  /// A new bookmark at [at].
  Bookmark.at(this.at)
    : id = newAnnotationId(),
      updated = DateTime.now().toUtc(),
      deleted = false;

  /// The same bookmark on every device: what [mergedBookmarks] matches.
  final String id;
  final double at;

  /// When it last changed: of two devices' versions, the later wins.
  final DateTime updated;

  /// Removed, but kept so that the removal reaches the other devices.
  final bool deleted;

  Bookmark copyWith({DateTime? updated}) => Bookmark(
    id: id,
    at: at,
    updated: updated ?? this.updated,
    deleted: deleted,
  );

  /// The mark left when it is removed at [when].
  Bookmark removedAt(DateTime when) =>
      Bookmark(id: id, at: at, updated: when, deleted: true);

  Map<String, Object> toJson() => {
    'id': id,
    'at': at,
    'updated': updated.toUtc().toIso8601String(),
    if (deleted) 'deleted': true,
  };

  /// Null for an entry that makes no sense (an edited file, another
  /// device's bad entry).
  static Bookmark? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final id = json['id'];
    final at = json['at'];
    if (!isAnnotationId(id) || at is! num || at < 0 || at > 1) return null;
    return Bookmark(
      id: id as String,
      at: at.toDouble(),
      updated:
          annotationDate(json['updated']) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      deleted: json['deleted'] == true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Bookmark &&
      other.id == id &&
      other.at == at &&
      other.updated == updated &&
      other.deleted == deleted;

  @override
  int get hashCode => Object.hash(id, at, updated, deleted);

  @override
  String toString() => 'Bookmark($id at $at${deleted ? ', removed' : ''})';
}

/// One list of bookmarks from this device's ([local]) and the server's
/// ([remote]), matched by id, as [mergedHighlights] does.
List<Bookmark> mergedBookmarks(List<Bookmark> local, List<Bookmark> remote) {
  final byId = {for (final b in local) b.id: b};
  for (final theirs in remote) {
    final ours = byId[theirs.id];
    if (ours == null ||
        theirsWins(
          theirs: theirs.updated,
          theirsDeleted: theirs.deleted,
          ours: ours.updated,
          oursDeleted: ours.deleted,
        )) {
      byId[theirs.id] = theirs;
    }
  }
  return byId.values.toList()..sort(byPosition);
}

/// The book's order; one id before another at the same place, so that two
/// devices list the same bookmarks alike.
int byPosition(Bookmark a, Bookmark b) {
  final place = a.at.compareTo(b.at);
  return place != 0 ? place : a.id.compareTo(b.id);
}
