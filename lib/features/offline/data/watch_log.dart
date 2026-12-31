import 'package:flutter/foundation.dart';

import '../../../api/models/base_item_dto.dart';
import '../../../api/models/server_configuration.dart';
import '../../../api/models/user_item_data_dto.dart';
import '../../../core/ticks.dart';

/// What the user did with an item that the server has not heard of: the
/// place they left it at, whether they finished it, and when. Null: that
/// did not change.
@immutable
class WatchChange {
  const WatchChange({required this.at, this.position, this.played});

  final DateTime at;

  /// In ticks, on the server's scale.
  final int? position;
  final bool? played;

  /// This change, then [next].
  WatchChange then(WatchChange next) => WatchChange(
    at: next.at,
    position: next.position ?? position,
    played: next.played ?? played,
  );

  /// What of it still goes to a server that has the item last played at
  /// [last]; null for nothing. Something more recent there (another device)
  /// wins over the place kept here; that it was watched goes all the same.
  WatchChange? against(DateTime? last) {
    if (last == null || !last.isAfter(at)) return this;
    return played ?? false ? WatchChange(at: last, played: true) : null;
  }

  Map<String, Object?> toJson() => {
    'at': at.millisecondsSinceEpoch,
    'position': ?position,
    'played': ?played,
  };

  static WatchChange fromJson(Map<String, dynamic> json) => WatchChange(
    at: DateTime.fromMillisecondsSinceEpoch(json['at'] as int),
    position: json['position'] as int?,
    played: json['played'] as bool?,
  );

  @override
  bool operator ==(Object other) =>
      other is WatchChange &&
      other.at == at &&
      other.position == position &&
      other.played == played;

  @override
  int get hashCode => Object.hash(at, position, played);

  @override
  String toString() => 'WatchChange($at, position $position, played $played)';
}

/// What leaving [item] at [position] (ticks) means, as the server works it
/// out from the playback reports (12.4, UpdatePlayState): the start is not
/// worth a place, the end counts as watched, and a song keeps no place.
/// Offline the app has to: the server takes what it is sent later as it
/// comes. Not for a book, whose reader says when it was read.
({int position, bool? played}) placeLeftAt(
  BaseItemDto item,
  int position,
  ServerConfiguration limits,
) {
  const watched = (position: 0, played: true);
  if (item.type == BaseItemKind.audio) return watched;
  final length = item.runTimeTicks ?? 0;
  if (length <= 0) return watched;
  if (position <= 0) return (position: 0, played: null);
  final percent = position / length * 100;
  if (percent < limits.minResumePct) return (position: 0, played: null);
  if (percent > limits.maxResumePct ||
      position >= length - durationToTicks(const Duration(seconds: 1)) ||
      ticksToDuration(length).inSeconds < limits.minResumeDurationSeconds) {
    return watched;
  }
  return (position: position, played: null);
}

/// The user's watch state as this device knows it: what the server last
/// said of each download, and what happened since that it has not heard of.
@immutable
class WatchLog {
  const WatchLog({
    this.changes = const {},
    this.known = const {},
    this.limits = const ServerConfiguration(),
  });

  /// By item id, waiting for the server.
  final Map<String, WatchChange> changes;

  /// By item id, of what is on this device.
  final Map<String, UserItemDataDto> known;

  /// The server's rules, for [placeLeftAt].
  final ServerConfiguration limits;

  WatchLog copyWith({
    Map<String, WatchChange>? changes,
    Map<String, UserItemDataDto>? known,
    ServerConfiguration? limits,
  }) => WatchLog(
    changes: changes ?? this.changes,
    known: known ?? this.known,
    limits: limits ?? this.limits,
  );

  WatchLog changed(String itemId, WatchChange change) => copyWith(
    changes: {...changes, itemId: changes[itemId]?.then(change) ?? change},
  );

  WatchLog without(String itemId) => changes.containsKey(itemId)
      ? copyWith(changes: {...changes}..remove(itemId))
      : this;

  /// The user's state for [item], as they left it on this device.
  UserItemDataDto stateOf(BaseItemDto item) {
    final last = known[item.id] ?? item.userData ?? const UserItemDataDto();
    final change = changes[item.id];
    if (change == null) return last;
    final position = change.position ?? last.playbackPositionTicks;
    final length = item.runTimeTicks ?? 0;
    return last.copyWith(
      playbackPositionTicks: position,
      played: change.played ?? last.played,
      playedPercentage: position > 0 && length > 0
          ? (position / length * 100).clamp(0, 100).toDouble()
          : null,
      lastPlayedDate: change.at,
    );
  }

  Map<String, Object?> toJson() => {
    'changes': {for (final e in changes.entries) e.key: e.value.toJson()},
    'known': {for (final e in known.entries) e.key: e.value.toJson()},
    'limits': limits.toJson(),
  };

  /// Throws when [json] is no such log (a damaged file).
  static WatchLog fromJson(Map<String, dynamic> json) => WatchLog(
    changes: {
      for (final e in (json['changes'] as Map<String, dynamic>).entries)
        e.key: WatchChange.fromJson(e.value as Map<String, dynamic>),
    },
    known: {
      for (final e in (json['known'] as Map<String, dynamic>).entries)
        e.key: UserItemDataDto.fromJson(e.value as Map<String, dynamic>),
    },
    limits: ServerConfiguration.fromJson(
      json['limits'] as Map<String, dynamic>,
    ),
  );
}
