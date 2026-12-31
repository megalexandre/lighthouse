import 'dart:async';
import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/log.dart';
import 'download.dart';
import 'download_engine.dart';

/// Downloads that go on with the app closed: the system runs them (a
/// user-initiated data transfer on Android 14+, WorkManager below that),
/// with a notification, and starts them again after a lost network from
/// where they were.
class AndroidDownloadEngine implements DownloadEngine {
  final _downloader = FileDownloader();
  final _events = StreamController<DownloadEvent>.broadcast();

  /// Stopped by the app: what the system then says of them is no news.
  final _stopping = <String>{};

  /// Held (no network, no Wi-Fi), as far as the system tells.
  final _held = <String>{};
  bool _wifiOnly = false;
  bool _onWifi = true;

  static const _group = 'media';

  /// Unfinished files, in the downloads folder: what a killed app leaves is
  /// in one known place, out of the phone's backup.
  static const _unfinished = '.unfinished';

  @override
  Stream<DownloadEvent> get events => _events.stream;

  @override
  Future<void> start() async {
    final support = await getApplicationSupportDirectory();
    final unfinished = Directory('${support.path}/downloads/$_unfinished');
    await unfinished.create(recursive: true);
    await _downloader.configure(
      globalConfig: (Config.holdingQueue, (2, null, null)),
      androidConfig: (Config.tempFilePath, unfinished.path),
    );
    _downloader
      ..configureNotificationForGroup(
        _group,
        running: const TaskNotification('{displayName}', '{progress}'),
        paused: const TaskNotification('{displayName}', ''),
        progressBar: true,
      )
      ..updates.listen(_onUpdate);
    final connectivity = Connectivity();
    _network(await connectivity.checkConnectivity());
    connectivity.onConnectivityChanged.listen(_network);
    // Not its database of tasks: the downloads folder says what is wanted.
    await _downloader.start(doTrackTasks: false);
    if ((await _downloader.allTaskIds(group: _group)).isEmpty) {
      await _sweep(unfinished);
    }
  }

  /// With nothing under way, an unfinished file is one a killed app left: it
  /// starts over, and would never be used.
  Future<void> _sweep(Directory unfinished) async {
    try {
      await for (final file in unfinished.list()) {
        await file.delete();
      }
    } on FileSystemException catch (e) {
      log.warning('downloads', 'cannot remove unfinished files', e);
    }
  }

  void _network(List<ConnectivityResult> now) {
    _onWifi =
        now.contains(ConnectivityResult.wifi) ||
        now.contains(ConnectivityResult.ethernet);
    _held.forEach(_sayHeld);
  }

  void _sayHeld(String id) =>
      _events.add(DownloadWaiting(id, forWifi: _wifiOnly && !_onWifi));

  void _onUpdate(TaskUpdate update) {
    final id = update.task.taskId;
    switch (update) {
      case TaskProgressUpdate(:final progress, :final expectedFileSize):
        // Below 0 it is a status, which comes on its own.
        if (progress < 0 || progress > 1) return;
        _held.remove(id);
        final total = expectedFileSize > 0 ? expectedFileSize : null;
        _events.add(
          DownloadProgressed(
            id,
            total == null ? 0 : (progress * total).round(),
            total,
          ),
        );
      case TaskStatusUpdate(:final status, :final exception):
        _onStatus(id, status, exception);
    }
  }

  void _onStatus(String id, TaskStatus status, TaskException? exception) {
    if (status == TaskStatus.enqueued || status == TaskStatus.waitingToRetry) {
      _held.add(id);
      return _sayHeld(id);
    }
    _held.remove(id);
    switch (status) {
      case TaskStatus.complete:
        _events.add(DownloadFinished(id));
      case TaskStatus.paused:
        if (!_stopping.remove(id)) _events.add(DownloadPaused(id));
      case TaskStatus.canceled:
        if (!_stopping.remove(id)) _events.add(DownloadCancelled(id));
      case TaskStatus.notFound:
        _events.add(DownloadFailed(id, DownloadProblem.gone));
      case TaskStatus.failed:
        log.warning('downloads', 'failed', exception?.description);
        _events.add(_failure(id, exception));
      case TaskStatus.running ||
          TaskStatus.enqueued ||
          TaskStatus.waitingToRetry:
        break;
    }
  }

  static DownloadEvent _failure(String id, TaskException? e) => switch (e) {
    TaskHttpException(:final httpResponseCode) => switch (problemOfStatus(
      httpResponseCode,
    )) {
      final DownloadProblem problem => DownloadFailed(id, problem),
      null => DownloadInterrupted(id),
    },
    TaskFileSystemException(:final description) => DownloadFailed(
      id,
      RegExp('space|ENOSPC', caseSensitive: false).hasMatch(description)
          ? DownloadProblem.noSpace
          : DownloadProblem.other,
    ),
    // The last of the system's own tries: the app asks again, at the
    // address the server has by then.
    TaskConnectionException() ||
    TaskResumeException() => DownloadInterrupted(id),
    _ => DownloadFailed(id, DownloadProblem.other),
  };

  @override
  Future<Set<String>> active() async => {
    ...await _downloader.allTaskIds(group: _group),
  };

  @override
  Future<void> download(DownloadRequest request) async {
    _stopping.remove(request.id);
    final known = await _downloader.taskForId(request.id);
    if (known != null) {
      if (await _downloader.resume(known)) return;
      _stopping.add(request.id);
      await _downloader.cancelTaskWithId(request.id);
    }
    final target = File.fromUri(request.target);
    final support = await getApplicationSupportDirectory();
    final accepted = await _downloader.enqueue(
      DownloadTask(
        taskId: request.id,
        url: '${request.url}',
        headers: request.headers,
        baseDirectory: BaseDirectory.applicationSupport,
        directory: target.parent.path.substring(support.path.length + 1),
        filename: target.uri.pathSegments.last,
        displayName: request.title,
        group: _group,
        updates: Updates.statusAndProgress,
        // 0: a user-initiated data transfer (Android 14+).
        priority: 0,
        allowPause: true,
        retries: 10,
      ),
    );
    if (!accepted) _events.add(DownloadInterrupted(request.id));
  }

  @override
  Future<void> pause(String id) async {
    final task = await _downloader.taskForId(id);
    if (task == null) return;
    _stopping.add(id);
    // One that waits its turn has nothing to keep.
    if (task is DownloadTask && await _downloader.pause(task)) return;
    await _downloader.cancelTaskWithId(id);
  }

  @override
  Future<void> cancel(String id) async {
    if (await _downloader.taskForId(id) == null) return;
    _stopping.add(id);
    await _downloader.cancelTaskWithId(id);
  }

  @override
  Future<void> cancelAll() async {
    final ids = await _downloader.allTaskIds(group: _group);
    if (ids.isEmpty) return;
    _stopping.addAll(ids);
    await _downloader.cancelTasksWithIds(ids);
  }

  @override
  Future<void> setWifiOnly({required bool wifiOnly}) async {
    if (_wifiOnly == wifiOnly) return;
    _wifiOnly = wifiOnly;
    await _downloader.requireWiFi(
      wifiOnly ? RequireWiFi.forAllTasks : RequireWiFi.forNoTasks,
    );
    _held.forEach(_sayHeld);
  }

  @override
  Future<void> askToNotify() async {
    const notifications = PermissionType.notifications;
    final permissions = _downloader.permissions;
    if (await permissions.status(notifications) != PermissionStatus.granted) {
      await permissions.request(notifications);
    }
  }
}
