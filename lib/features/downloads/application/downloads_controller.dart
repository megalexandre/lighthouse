import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../api/models/base_item_dto.dart';
import '../../../core/failure.dart';
import '../../../core/log.dart';
import '../../auth/application/auth_controller.dart';
import '../data/download.dart';
import '../data/download_engine.dart';
import '../data/download_source.dart';
import '../data/download_store.dart';
import 'downloads_providers.dart';

/// The signed-in user's downloads, by item id: under way, stopped and done.
final downloadsProvider =
    AsyncNotifierProvider<DownloadsController, Map<String, Download>>(
      DownloadsController.new,
    );

/// One item's download, or null.
final downloadProvider = Provider.autoDispose.family<Download?, String>(
  (ref, id) => ref.watch(downloadsProvider.select((all) => all.value?[id])),
);

/// Starts, stops and removes downloads, and keeps on the device how far each
/// is. What is wanted is what the store says; the engine only carries it out.
/// So a download the system forgot (the app killed, a restart) goes on when
/// the app opens.
class DownloadsController extends AsyncNotifier<Map<String, Download>> {
  /// Room left free on the device: a full disk breaks more than this app.
  static const spareSpace = 200 * 1024 * 1024;

  /// How long to wait before asking again for a download whose server did
  /// not answer the engine.
  static const askAgain = Duration(seconds: 30);

  late DownloadEngine _engine;
  DownloadStore? _store;
  Future<void>? _started;

  /// What is still to be made ready for the engine, in the order asked for:
  /// one at a time, or a whole series would ask the server for everything
  /// at once.
  final _line = <String>[];
  bool _working = false;

  /// What the engine gave up on, and the front of [_line] when the server
  /// does not answer: asked for again when [_retry] is due.
  final _resting = <String>{};
  Timer? _retry;

  /// Those just described: not asked about again.
  final _described = <String>{};

  Map<String, Download> get _all => state.value ?? const {};
  DownloadSource? get _source => ref.read(downloadSourceProvider);

  @override
  Future<Map<String, Download>> build() async {
    if (!ref.watch(downloadsSupportedProvider)) return const {};
    _store = ref.watch(downloadStoreProvider);
    _engine = ref.watch(downloadEngineProvider);
    ref.onDispose(() {
      _retry?.cancel();
      _retry = null;
      _line.clear();
      _resting.clear();
      _described.clear();
    });
    final store = _store;
    if (store == null) {
      // Signed out, not still starting: the token of what is under way is
      // no good. It stays wanted, for when the same user is back.
      final signedOut = ref.watch(
        authControllerProvider.select((auth) => auth.hasValue),
      );
      if (signedOut) {
        await _start();
        await _engine.cancelAll();
      }
      return const {};
    }
    final events = _engine.events.listen((event) => unawaited(_on(event)));
    ref.onDispose(events.cancel);
    final stored = await store.load();
    // Once the list is out: what goes on from here changes it.
    Timer.run(() => unawaited(_goOn()));
    return {for (final d in stored) d.id: d};
  }

  /// The engine starts once, whoever signs in after.
  Future<void> _start() => _started ??= _engine.start();

  /// Carries on with what an earlier run left.
  Future<void> _goOn() async {
    if (!ref.mounted) return;
    final store = _store;
    if (store == null) return;
    // The new value itself: at this moment `.future` still has the old one.
    ref.listen(wifiOnlyProvider, (_, choice) {
      if (choice.value case final bool wifiOnly) {
        unawaited(_applyWifiRule(wifiOnly));
      }
    });
    await _applyWifiRule();
    await _start();
    final active = await _engine.active();
    final wanted = <String>[];
    // In the order they were asked for: the disk has none.
    for (final d
        in _all.values.toList()..sort((a, b) => a.added.compareTo(b.added))) {
      if (!ref.mounted) return;
      final size = await store.sizeOf(d.id, d.fileName);
      switch (d.stage) {
        case DownloadStage.done when size == null:
          log.warning('downloads', 'the file of "${d.item.name}" is gone');
          await _keep(d.copyWith(stage: .failed, problem: .incomplete));
        case DownloadStage.done:
          _show(d.copyWith(received: size));
        case DownloadStage.queued when size != null && d.prepared:
          await _finish(d.id);
        case DownloadStage.queued when !active.contains(d.id):
          wanted.add(d.id);
        case DownloadStage.queued ||
            DownloadStage.paused ||
            DownloadStage.failed:
          break;
      }
    }
    _bring(wanted);
  }

  Future<void> _applyWifiRule([bool? chosen]) async {
    if (!ref.read(wifiRuleProvider)) return;
    final bool wifiOnly = chosen ?? await ref.read(wifiOnlyProvider.future);
    if (ref.mounted) await _engine.setWifiOnly(wifiOnly: wifiOnly);
  }

  void _show(Download download) {
    if (ref.mounted) state = AsyncData({..._all, download.id: download});
  }

  /// Shows [download] and keeps it on the device.
  Future<void> _keep(Download download) async {
    _show(download);
    await _store?.save(download);
  }

  /// Downloads [item]. Throws a [Failure] when it cannot start: no room, or
  /// the server says no.
  Future<void> add(BaseItemDto item) async {
    final store = _store;
    final source = _source;
    if (store == null || source == null || _all.containsKey(item.id)) return;
    await _checkSpace(store, sizeOf(item));
    unawaited(_askToNotify());
    final described = await source.describe(item.id);
    if (!ref.mounted || _all.containsKey(item.id)) return;
    await _keep(described);
    _described.add(item.id);
    _bring([item.id]);
  }

  /// Downloads [files] (`DownloadSource.filesIn`), in that order, but for
  /// what is here or on its way. Throws a [Failure] when they do not fit.
  Future<void> addAll(List<Download> files) async {
    final store = _store;
    if (store == null) return;
    final missing = [
      for (final d in files)
        if (!_all.containsKey(d.id)) d,
    ];
    if (missing.isEmpty) return;
    await _checkSpace(store, missing.fold(0, (sum, d) => sum! + (d.size ?? 0)));
    unawaited(_askToNotify());
    final now = DateTime.now();
    final kept = <String, Download>{};
    try {
      for (final (at, file) in missing.indexed) {
        final wanted = file.copyWith(
          added: now.add(Duration(milliseconds: at)),
        );
        await store.save(wanted);
        kept[wanted.id] = wanted;
      }
    } finally {
      // Those the disk took are wanted, also when it filled up halfway. Not
      // signed out meanwhile: then they wait for the same user.
      if (ref.mounted && identical(store, _store)) {
        state = AsyncData({...kept, ..._all});
        _bring(kept.keys);
      }
    }
  }

  Future<void> _askToNotify() async {
    try {
      await _start();
      await _engine.askToNotify();
    } on Exception catch (e) {
      // Downloads go on without a notification.
      log.warning('downloads', 'could not ask to notify', e);
    }
  }

  /// The size of [item]'s file, in bytes, as the server gives it; null when
  /// it does not (a book).
  static int? sizeOf(BaseItemDto item) =>
      (item.mediaSources.where((s) => s.id == item.id).firstOrNull ??
              item.mediaSources.firstOrNull)
          ?.size;

  /// Throws [NotEnoughSpace] when [size] does not fit with what is still to
  /// come of the others.
  Future<void> _checkSpace(DownloadStore store, int? size) async {
    final free = await store.freeSpace();
    if (free == null) return;
    final coming = [
      for (final d in _all.values)
        if (d.stage == DownloadStage.queued) (d.size ?? 0) - d.received,
    ].fold(0, (sum, rest) => sum + (rest > 0 ? rest : 0));
    final needed = (size ?? 0) + coming + spareSpace;
    if (needed > free) throw NotEnoughSpace(needed: needed, free: free);
  }

  /// Makes [ids] ready and has the engine bring them, after those in line.
  void _bring(Iterable<String> ids) {
    _retry?.cancel();
    _retry = null;
    for (final id in [..._resting, ...ids]) {
      if (!_line.contains(id)) _line.add(id);
    }
    _resting.clear();
    unawaited(_work());
  }

  Future<void> _work() async {
    if (_working) return;
    _working = true;
    try {
      while (ref.mounted && _line.isNotEmpty) {
        final id = _line.removeAt(0);
        if (await _prepare(id)) continue;
        // The server is away: the others would find the same.
        if (_wants(id)) _line.insert(0, id);
        return _askLater();
      }
    } finally {
      _working = false;
    }
  }

  void _askLater() {
    if (ref.mounted) _retry ??= Timer(askAgain, () => _bring(const []));
  }

  /// Gets what goes beside the file, if that is still to be done, then has
  /// the engine bring the file. False when the server does not answer.
  Future<bool> _prepare(String id) async {
    final store = _store;
    final source = _source;
    if (store == null || source == null || !_wants(id)) return true;
    try {
      var download = _all[id]!;
      if (!download.prepared) {
        // One of a group, of which only a list was asked for; or one a
        // closed app left halfway.
        if (!_described.remove(id)) {
          final full = await source.describe(id);
          if (!_wants(id)) return true;
          download = _all[id]!.describedAs(full);
          await _keep(download);
        }
        final subtitles = <int, String>{};
        for (final extra in source.extras(download)) {
          try {
            final bytes = await extra.fetch();
            // Removed or signed out meanwhile.
            if (!_wants(id)) return true;
            await store.writeExtra(id, extra.name, bytes);
            if (extra.subtitle case final int index) {
              subtitles[index] = extra.name;
            }
          } on ServerUnreachable {
            rethrow;
          } on ServerError catch (e) {
            // One picture less is no reason not to have the film.
            log.warning('downloads', 'without ${extra.name}', e);
          }
        }
        if (!_wants(id)) return true;
        download = _all[id]!.copyWith(subtitles: subtitles, prepared: true);
        await _keep(download);
      }
      final target = await store.locate(id, download.fileName);
      final request = await source.request(download, target);
      if (!_wants(id)) return true;
      await _start();
      await _engine.download(request);
    } on ServerUnreachable {
      return false;
    } on StorageFailure catch (e) {
      log.warning('downloads', 'cannot keep a download', e);
      _fail(id, DownloadProblem.noSpace);
    } on ServerError catch (e) {
      log.warning('downloads', 'cannot start a download', e);
      _fail(id, switch (e.statusCode) {
        final int status => problemOfStatus(status) ?? DownloadProblem.other,
        null => DownloadProblem.other,
      });
    } on Failure catch (e) {
      log.warning('downloads', 'cannot start a download', e);
      _fail(id, DownloadProblem.other);
    }
    return true;
  }

  bool _wants(String id) =>
      ref.mounted && _all[id]?.stage == DownloadStage.queued;

  /// Asks for [id] again in a while: the engine gave up on the server.
  void _later(String id) {
    if (!_wants(id)) return;
    _show(_all[id]!.copyWith(activity: Activity.waiting));
    _resting.add(id);
    _askLater();
  }

  /// Out of line: nothing more is asked for [id].
  void _leaveLine(String id) {
    _line.remove(id);
    _resting.remove(id);
    _described.remove(id);
  }

  void _fail(String id, DownloadProblem problem) {
    final download = ref.mounted ? _all[id] : null;
    if (download == null) return;
    unawaited(_quietly(download.copyWith(stage: .failed, problem: problem)));
  }

  /// [_keep], where there is nobody to tell that the disk refused.
  Future<void> _quietly(Download download) async {
    try {
      await _keep(download);
    } on StorageFailure catch (e) {
      log.warning('downloads', 'not saved', e);
    }
  }

  Future<void> _on(DownloadEvent event) async {
    if (!ref.mounted) return;
    final download = _all[event.id];
    if (download == null) return;
    switch (event) {
      case DownloadCancelled():
        await remove(event.id);
      case DownloadPaused() when download.stage == .queued:
        await _quietly(download.copyWith(stage: .paused));
      // Said before it was paused or removed here.
      case _ when download.stage != .queued:
        // The notification's "resume".
        if (event is DownloadProgressed && download.stage == .paused) {
          await _quietly(download.copyWith(stage: .queued));
        }
      case DownloadWaiting(:final forWifi):
        _show(
          download.copyWith(activity: forWifi ? .waitingForWifi : .waiting),
        );
      case DownloadProgressed(:final received, :final total):
        final next = download.copyWith(
          activity: .running,
          received: received,
          size: download.size ?? total,
        );
        // Kept once the size is known; how far it is, the file says.
        next.size == download.size ? _show(next) : await _quietly(next);
      case DownloadFinished():
        await _finish(event.id);
      case DownloadFailed(:final problem):
        _fail(event.id, problem);
      case DownloadInterrupted():
        _later(event.id);
      case DownloadPaused():
        break;
    }
  }

  /// The engine says [id] is whole: is it?
  Future<void> _finish(String id) async {
    final store = _store;
    final download = _all[id];
    if (store == null || download == null) return;
    final size = await store.sizeOf(id, download.fileName);
    if (!ref.mounted || _all[id]?.stage != DownloadStage.queued) return;
    if (size == null || size == 0 || (download.size ?? size) != size) {
      log.warning('downloads', 'came with $size of ${download.size} bytes');
      await store.removeFile(id, download.fileName);
      return _fail(id, DownloadProblem.incomplete);
    }
    await _quietly(
      _all[id]!.copyWith(stage: .done, size: size, received: size),
    );
    log.info('downloads', '"${download.item.name}" is here: $size bytes');
  }

  /// Stops the download [id], keeping what came.
  Future<void> pause(String id) async {
    final download = _all[id];
    if (download == null || download.stage != DownloadStage.queued) return;
    _leaveLine(id);
    await _quietly(download.copyWith(stage: .paused));
    await _engine.pause(id);
  }

  /// Goes on with a download paused or failed.
  Future<void> resume(String id) async {
    final download = _all[id];
    if (download == null ||
        download.done ||
        download.stage == DownloadStage.queued) {
      return;
    }
    await _quietly(download.copyWith(stage: .queued, activity: .waiting));
    _bring([id]);
  }

  /// [pause], for several. The last ones first: else the engine would start
  /// each next one as the one before it stops.
  Future<void> pauseAll(Iterable<String> ids) async {
    for (final id in ids.toList().reversed) {
      await pause(id);
    }
  }

  /// [resume], for several, in that order.
  Future<void> resumeAll(Iterable<String> ids) async {
    for (final id in ids.toList()) {
      await resume(id);
    }
  }

  /// Removes the download [id] and its files.
  Future<void> remove(String id) async {
    if (!_all.containsKey(id)) return;
    _leaveLine(id);
    state = AsyncData({..._all}..remove(id));
    await _engine.cancel(id);
    await _store?.remove(id);
  }

  /// Removes [ids], or every download; the last ones first, as [pauseAll].
  Future<void> removeAll([Iterable<String>? ids]) async {
    for (final id in (ids ?? _all.keys).toList().reversed) {
      await remove(id);
    }
  }
}
