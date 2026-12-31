import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/models/base_item_dto.dart';
import 'package:lighthouse/api/models/server_configuration.dart';
import 'package:lighthouse/api/models/user_item_data_dto.dart';
import 'package:lighthouse/features/offline/data/watch_log.dart';

void main() {
  const second = 10000000;
  const limits = ServerConfiguration();
  BaseItemDto lasting(int? seconds, [BaseItemKind type = BaseItemKind.movie]) =>
      BaseItemDto(
        id: 'x',
        name: 'X',
        type: type,
        runTimeTicks: seconds == null ? null : seconds * second,
      );

  group('where a video was left, by the server’s rules', () {
    const kept = null;
    for (final (name, length, at, position, played) in [
      ('the first 5 % leave no place', 1000, 49, 0, kept),
      ('from 5 % on there is one', 1000, 50, 50, kept),
      ('at 90 % still', 1000, 900, 900, kept),
      ('past 90 % it was watched', 1000, 901, 0, true),
      ('the very start changes nothing else', 1000, 0, 0, kept),
      ('under five minutes it was watched', 299, 100, 0, true),
      ('five minutes long, it has a place', 300, 100, 100, kept),
      ('of unknown length it was watched', null, 100, 0, true),
    ]) {
      test(name, () {
        expect(placeLeftAt(lasting(length), at * second, limits), (
          position: position * second,
          played: played,
        ));
      });
    }

    test('a song heard at all was heard', () {
      expect(placeLeftAt(lasting(200, BaseItemKind.audio), 0, limits), (
        position: 0,
        played: true,
      ));
    });

    test('a server with rules of its own', () {
      const own = ServerConfiguration(
        minResumePct: 0,
        maxResumePct: 50,
        minResumeDurationSeconds: 0,
      );
      expect(placeLeftAt(lasting(10), 4 * second, own).position, 4 * second);
      expect(placeLeftAt(lasting(10), 6 * second, own).played, isTrue);
    });
  });

  group('a change and the server', () {
    final at = DateTime(2026, 12, 31, 20);
    final before = at.subtract(const Duration(hours: 1));
    final after = at.add(const Duration(hours: 1));

    test('nothing newer there: it goes whole', () {
      final change = WatchChange(at: at, position: 5, played: false);
      expect(change.against(null), change);
      expect(change.against(before), change);
      expect(change.against(at), change);
    });

    test('something newer there: the place is dropped', () {
      expect(WatchChange(at: at, position: 5).against(after), isNull);
      expect(
        WatchChange(at: at, position: 0, played: false).against(after),
        isNull,
      );
    });

    test('watched goes all the same, without moving the server’s date', () {
      expect(
        WatchChange(at: at, position: 0, played: true).against(after),
        WatchChange(at: after, played: true),
      );
    });

    test('a later change of the same item adds to it', () {
      expect(
        WatchChange(
          at: before,
          position: 0,
          played: true,
        ).then(WatchChange(at: at, position: 7)),
        WatchChange(at: at, position: 7, played: true),
      );
    });
  });

  test('the state shown: the server’s, then what happened since', () {
    final at = DateTime(2026, 12, 31);
    final item = lasting(1000).copyWith(
      userData: const UserItemDataDto(playbackPositionTicks: 100 * second),
    );
    const none = WatchLog();
    expect(none.stateOf(item).playbackPositionTicks, 100 * second);
    final known = none.copyWith(
      known: {'x': const UserItemDataDto(playbackPositionTicks: 200 * second)},
    );
    expect(known.stateOf(item).playbackPositionTicks, 200 * second);
    final state = known
        .changed('x', WatchChange(at: at, position: 300 * second))
        .stateOf(item);
    expect(state.playbackPositionTicks, 300 * second);
    expect(state.playedPercentage, 30);
    expect(state.lastPlayedDate, at);
  });

  test('kept as JSON and read back', () {
    final log = WatchLog(
      changes: {
        'a': WatchChange(at: DateTime(2026, 12, 31), position: 1),
        'b': WatchChange(at: DateTime(2026, 12, 30), played: true),
      },
      known: {
        'c': UserItemDataDto(played: true, lastPlayedDate: DateTime(2026)),
      },
      limits: const ServerConfiguration(minResumePct: 3),
    );
    final read = WatchLog.fromJson(
      jsonDecode(jsonEncode(log.toJson())) as Map<String, dynamic>,
    );
    expect(read.changes, log.changes);
    expect(read.known, log.known);
    expect(read.limits, log.limits);
  });
}
