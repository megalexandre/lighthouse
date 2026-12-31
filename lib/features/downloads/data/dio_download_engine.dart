import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:dio/dio.dart';

import '../../../core/log.dart';
import 'download.dart';
import 'download_engine.dart';

/// Downloads while the app is open (Linux). What came of a file stays
/// beside it (`.part`), so the next run of the app goes on from there.
class DioDownloadEngine implements DownloadEngine {
  DioDownloadEngine({
    HttpClientAdapter? adapter,
    this.atOnce = 2,
    this.wait = _backoff,
    this.sayEvery = const Duration(milliseconds: 500),
  }) : _dio = Dio(
         BaseOptions(
           connectTimeout: const Duration(seconds: 10),
           receiveTimeout: const Duration(seconds: 30),
           responseType: ResponseType.stream,
           validateStatus: (_) => true,
         ),
       ) {
    if (adapter != null) _dio.httpClientAdapter = adapter;
  }

  final Dio _dio;
  final int atOnce;

  /// How long to wait before try number n (from 0) after one that failed.
  final Duration Function(int attempt) wait;
  final Duration sayEvery;

  static Duration _backoff(int attempt) =>
      Duration(seconds: math.min(30, 2 << math.min(attempt, 4)));

  final _events = StreamController<DownloadEvent>.broadcast();
  final _queue = <DownloadRequest>[];
  final _running = <String, CancelToken>{};
  final _ended = <String, Future<void>>{};

  /// What came of [target] so far, and beside it the date the server gave
  /// the file: the rest is asked for only if it is still that one.
  static File _part(Uri target) => File('${target.toFilePath()}.part');
  static File _date(Uri target) => File('${target.toFilePath()}.date');

  @override
  Stream<DownloadEvent> get events => _events.stream;

  @override
  Future<void> start() async {}

  @override
  Future<Set<String>> active() async => {
    for (final r in _queue) r.id,
    ..._running.keys,
  };

  @override
  Future<void> download(DownloadRequest request) async {
    // One paused a moment ago may still be closing its file.
    await _ended[request.id];
    if ((await active()).contains(request.id)) return;
    _queue.add(request);
    _events.add(DownloadWaiting(request.id));
    _next();
  }

  void _next() {
    while (_running.length < atOnce && _queue.isNotEmpty) {
      final request = _queue.removeAt(0);
      final cancel = _running[request.id] = CancelToken();
      _ended[request.id] = _run(request, cancel).whenComplete(() {
        _running.remove(request.id);
        unawaited(_ended.remove(request.id));
        _next();
      });
    }
  }

  @override
  Future<void> pause(String id) async {
    _queue.removeWhere((r) => r.id == id);
    _running[id]?.cancel();
    await _ended[id];
  }

  /// What came goes with the download's folder, which the store removes.
  @override
  Future<void> cancel(String id) => pause(id);

  @override
  Future<void> cancelAll() async {
    for (final id in await active()) {
      await pause(id);
    }
  }

  /// A computer has no mobile data to spare.
  @override
  Future<void> setWifiOnly({required bool wifiOnly}) async {}

  @override
  Future<void> askToNotify() async {}

  Future<void> _run(DownloadRequest request, CancelToken cancel) async {
    final id = request.id;
    for (var attempt = 0; ; attempt++) {
      final before = await _lengthOf(_part(request.target));
      try {
        await _transfer(request, cancel);
        if (!cancel.isCancelled) _events.add(DownloadFinished(id));
        return;
      } on _Refused catch (e) {
        log.warning('downloads', 'the server answered ${e.status}');
        final problem = problemOfStatus(e.status);
        if (problem != null) {
          _events.add(DownloadFailed(id, problem));
          return;
        }
      } on FileSystemException catch (e) {
        log.warning('downloads', 'cannot write the file', e);
        _events.add(
          DownloadFailed(
            id,
            // ENOSPC, EDQUOT.
            e.osError?.errorCode == 28 || e.osError?.errorCode == 122
                ? DownloadProblem.noSpace
                : DownloadProblem.other,
          ),
        );
        return;
      } on Exception catch (e) {
        if (cancel.isCancelled) return;
        log.info('downloads', 'interrupted, trying again: ${e.runtimeType}');
      }
      if (cancel.isCancelled) return;
      // It got somewhere: the next try is the first again.
      if (await _lengthOf(_part(request.target)) > before) attempt = 0;
      _events.add(DownloadWaiting(id));
      await Future.any([
        Future<void>.delayed(wait(attempt)),
        cancel.whenCancel,
      ]);
      if (cancel.isCancelled) return;
    }
  }

  static Future<int> _lengthOf(File file) async =>
      file.existsSync() ? file.length() : 0;

  Future<void> _transfer(DownloadRequest request, CancelToken cancel) async {
    final part = _part(request.target);
    final date = _date(request.target);
    await part.parent.create(recursive: true);
    var from = await _lengthOf(part);
    final known = date.existsSync() ? await date.readAsString() : null;
    if (from > 0 && known == null) from = 0;
    final response = await _dio.getUri<ResponseBody>(
      request.url,
      cancelToken: cancel,
      options: Options(
        headers: {
          ...request.headers,
          // As it is: a compressed answer has no ranges.
          'Accept-Encoding': 'identity',
          if (from > 0) ...{'Range': 'bytes=$from-', 'If-Range': known},
        },
      ),
    );
    final body = response.data!;
    final status = response.statusCode ?? 0;
    if (status == 416 && from > 0) {
      // Nothing after what is here: either it was whole, or it is another
      // file's. From the start, to be sure.
      await body.stream.drain<void>();
      await part.delete();
      return _transfer(request, cancel);
    }
    if (status != 200 && status != 206) {
      await body.stream.drain<void>();
      throw _Refused(status);
    }
    // 200 to a range: the server's file changed, and comes whole.
    if (status == 200) from = 0;
    final length = int.tryParse(
      response.headers.value(Headers.contentLengthHeader) ?? '',
    );
    final total = length == null ? null : from + length;
    final modified = response.headers.value(HttpHeaders.lastModifiedHeader);
    if (from == 0) {
      if (modified != null) {
        await date.writeAsString(modified, flush: true);
      } else if (date.existsSync()) {
        await date.delete();
      }
    }

    var received = from;
    final said = Stopwatch()..start();
    _events.add(DownloadProgressed(request.id, received, total));
    final out = await part.open(
      mode: from == 0 ? FileMode.writeOnly : FileMode.writeOnlyAppend,
    );
    try {
      await for (final bytes in body.stream) {
        await out.writeFrom(bytes);
        received += bytes.length;
        if (cancel.isCancelled) return;
        if (said.elapsed >= sayEvery) {
          said.reset();
          _events.add(DownloadProgressed(request.id, received, total));
        }
      }
      await out.flush();
    } finally {
      await out.close();
    }
    if (cancel.isCancelled) return;
    if (total != null && received != total) {
      throw HttpException('connection closed at $received of $total');
    }
    _events.add(DownloadProgressed(request.id, received, total));
    await part.rename(request.target.toFilePath());
    if (date.existsSync()) await date.delete();
  }
}

class _Refused implements Exception {
  const _Refused(this.status);
  final int status;
}
