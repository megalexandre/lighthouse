import 'dart:math';

/// What bookmarks and highlights share to travel between devices: an id
/// that is the same on all of them, and a merge by it.

/// A new, random id: 32 hex digits.
String newAnnotationId() {
  final random = Random.secure();
  return [
    for (var i = 0; i < 16; i++)
      random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ].join();
}

/// Ids come from other devices too: letters, digits, '-' and '_' only.
bool isAnnotationId(Object? id) =>
    id is String && RegExp(r'^[\w-]{1,64}$').hasMatch(id);

/// Another device's entry may be anything: a wrong type is no date.
DateTime? annotationDate(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

/// Of two versions of one annotation, whether [theirs] wins over [ours]:
/// the later change, and on a tie, a removal.
bool theirsWins({
  required DateTime theirs,
  required bool theirsDeleted,
  required DateTime ours,
  required bool oursDeleted,
}) => theirs.isAfter(ours) || (theirs == ours && theirsDeleted && !oursDeleted);
