import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../api/models/base_item_dto.dart';
import '../../../core/failure.dart';
import '../../../core/log.dart';
import '../../../core/storage.dart';
import '../../../core/theme/appearance.dart';
import '../../../core/ticks.dart';
import '../../downloads/application/downloads_controller.dart';
import '../../downloads/application/downloads_providers.dart';
import '../../downloads/data/download.dart';
import '../../downloads/data/download_store.dart';
import '../../library/application/library_providers.dart';
import '../../player/data/playback_repository.dart';
import '../../reader/data/book_repository.dart';
import '../../server/application/connection_controller.dart';
import '../data/watch_log.dart';
import '../data/watch_server.dart';
import 'offline_providers.dart';

/// The signed-in user's [WatchLog], kept on the device: closing the app
/// loses nothing of what was watched or read while the server was away.
final watchLogProvider = AsyncNotifierProvider<WatchLogController, WatchLog>(
  WatchLogController.new,
);

/// Sends what waits for the server, and asks what it knows of the downloads,
/// whenever either may have changed: the app opens, the server is back, a
/// download comes, something was watched. The app listens to it.
final watchSyncProvider = Provider<void>((ref) {
  final online = ref.watch(connectionProvider.select((c) => c.reachable));
  final owner = ref.watch(downloadsOwnerProvider);
  ref
    ..watch(downloadedIdsProvider)
    ..watch(watchStateProvider);
  if (!online || owner == null) return;
  final log = ref.read(watchLogProvider.notifier);
  unawaited(Future.microtask(log.sync));
});

class WatchLogController extends AsyncNotifier<WatchLog> {
  // Not only in `state`: the player and the reader still save when the app
  // closes, with the providers gone.
  WatchLog _log = const WatchLog();
  late KeyValueStore _store;
  String? _key;
  Future<void> _loading = Future.value();
  Future<void> _writing = Future.value();
  Future<void>? _syncing;
  bool _syncAgain = false;
  bool _limitsAsked = false;

  @override
  Future<WatchLog> build() async {
    final owner = ref.watch(downloadsOwnerProvider);
    _store = ref.watch(appFilesStoreProvider);
    _key = owner == null
        ? null
        : 'watch-${downloadKey([owner.serverId, owner.userId])}';
    _log = const WatchLog();
    _limitsAsked = false;
    await (_loading = _load(_key));
    return _log;
  }

  Future<void> _load(String? key) async {
    if (key == null) return;
    // What was just written for the same user (signed out and in again).
    await _writing;
    final raw = await _store.read(key);
    if (raw == null || key != _key) return;
    try {
      _log = WatchLog.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object catch (e) {
      log.warning('offline', 'the watch log cannot be read', e);
    }
  }

  void _set(WatchLog next) {
    if (identical(next, _log)) return;
    _log = next;
    if (ref.mounted) state = AsyncData(next);
    final key = _key;
    final store = _store;
    if (key == null) return;
    _writing = _writing.then((_) async {
      try {
        await store.write(key, jsonEncode(next.toJson()));
      } on Failure catch (e) {
        log.warning('offline', 'the watch log was not saved', e);
      }
    });
  }

  bool get _away => ref.mounted && !ref.read(connectionProvider).reachable;

  /// Keeps [change] for the server, over an older one of the same item.
  Future<void> keep(String itemId, WatchChange change) async {
    final key = _key;
    await _loading;
    // Signed out (or someone else signed in) meanwhile: not theirs.
    if (key == null || key != _key) return;
    _set(_log.changed(itemId, change));
    await _writing;
  }

  /// Keeps the place [item] is played at (ticks) while the server is away.
  Future<void> keepPlace(BaseItemDto item, int position) async {
    await _loading;
    final left = placeLeftAt(item, position, _log.limits);
    await keep(
      item.id,
      WatchChange(
        at: DateTime.now(),
        position: left.position,
        played: left.played,
      ),
    );
  }

  /// The server took a newer state of [itemId] than the one kept here.
  void settled(String itemId) => _set(_log.without(itemId));

  /// Whether reports go straight to the log: nothing answers them.
  bool get away => _away;

  /// The whole downloads [item] stands for: itself, or those of a series, a
  /// season or an album.
  List<Download> _downloadsOf(BaseItemDto item) => [
    for (final d in (ref.read(downloadsProvider).value ?? const {}).values)
      if (d.done &&
          (d.id == item.id ||
              d.item.seriesId == item.id ||
              d.item.seasonId == item.id ||
              d.item.albumId == item.id))
        d,
  ];

  /// Marks [item] watched (or read) or not. While the server is away, what
  /// is on this device of it is marked here, and the server hears later;
  /// what is not fails as any call does.
  Future<void> mark(BaseItemDto item, {required bool played}) => _change(
    item,
    WatchChange(at: DateTime.now(), position: 0, played: played),
    () => item.type == BaseItemKind.book
        ? ref.read(bookRepositoryProvider).setRead(item.id, read: played)
        : ref
              .read(playbackRepositoryProvider)
              .setPlayed(item.id, played: played),
  );

  /// Puts [item]'s place at [position]: zero takes it off Continue watching.
  Future<void> setPlace(BaseItemDto item, Duration position) => _change(
    item,
    WatchChange(at: DateTime.now(), position: durationToTicks(position)),
    () => ref.read(playbackRepositoryProvider).setPosition(item.id, position),
  );

  Future<void> _change(
    BaseItemDto item,
    WatchChange change,
    Future<void> Function() send,
  ) async {
    final here = _downloadsOf(item);
    if (!_away || here.isEmpty) {
      try {
        await send();
        settled(item.id);
        return;
      } on ServerUnreachable {
        if (here.isEmpty) rethrow;
      }
    }
    for (final download in here) {
      await keep(download.id, change);
    }
  }

  /// Sends what waits and asks what the server knows of the downloads. One
  /// at a time: asked again meanwhile, it runs once more after that.
  Future<void> sync() {
    _syncAgain = true;
    return _syncing ??= () async {
      try {
        while (_syncAgain && ref.mounted) {
          _syncAgain = false;
          await _sync();
        }
      } finally {
        _syncing = null;
      }
    }();
  }

  Future<void> _sync() async {
    if (!ref.mounted) return;
    final key = _key;
    await _loading;
    if (!ref.mounted || key == null || key != _key || _away) return;
    final server = ref.read(watchServerProvider);
    final here = ref
        .read(downloadedIdsProvider)
        .split('\n')
        .where((id) => id.isNotEmpty)
        .toSet();
    final waiting = _log.changes;
    if (server == null || (here.isEmpty && waiting.isEmpty)) return;
    try {
      if (!_limitsAsked) {
        await _askLimits(server);
        // Another user meanwhile: what follows is not theirs.
        if (key != _key) return;
        // Not when it got no answer: asked again with the next sync.
        _limitsAsked = true;
      }
      final states = await server.states({...here, ...waiting.keys}.toList());
      var sent = false;
      for (final MapEntry(key: id, value: change) in waiting.entries) {
        if (key != _key) return;
        final state = states[id];
        if (state == null) {
          log.info('offline', 'what was watched is no longer on the server');
        } else {
          final news = change.against(state.lastPlayedDate);
          if (news == null) {
            log.info('offline', 'the server has a newer place: kept that');
          } else {
            try {
              states[id] = await server.send(id, news);
              sent = true;
              log.info('offline', 'sent what was watched while away');
            } on ServerError catch (e) {
              // That one stays; the others may go.
              log.warning('offline', 'the server did not take a change', e);
              continue;
            }
          }
        }
        // Changed again meanwhile: that is still to be sent.
        if (key == _key && _log.changes[id] == change) _set(_log.without(id));
      }
      if (key != _key) return;
      _set(_log.copyWith(known: {for (final id in here) id: ?states[id]}));
      if (sent && ref.mounted) ref.read(watchStateProvider.notifier).changed();
    } on Failure catch (e) {
      log.warning('offline', 'the watch state was not synced', e);
    }
  }

  Future<void> _askLimits(WatchServer server) async {
    try {
      _set(_log.copyWith(limits: await server.limits()));
    } on ServerUnreachable {
      rethrow;
    } on Failure catch (e) {
      log.warning('offline', 'the server\u2019s rules were not read', e);
    }
  }
}
