// The Linux engine against a real HTTP server on this machine, which can
// cut the connection, change the file or refuse.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/downloads/data/dio_download_engine.dart';
import 'package:lighthouse/features/downloads/data/download.dart';
import 'package:lighthouse/features/downloads/data/download_engine.dart';

void main() {
  late HttpServer server;
  late Directory dir;
  late DioDownloadEngine engine;
  late List<DownloadEvent> events;

  var file = Uint8List(0);
  var modified = '';

  /// How many bytes each answer gives before the connection is cut, first
  /// answer first; none left: the whole of it.
  final cuts = <int>[];
  int? status;

  /// Holds every answer halfway, until completed.
  Completer<void>? hold;
  final ranges = <String?>[];

  Uint8List bytes(int length, [int seed = 0]) =>
      Uint8List.fromList([for (var i = 0; i < length; i++) (i + seed) % 251]);

  setUp(() async {
    file = bytes(300000);
    modified = 'Wed, 30 Dec 2026 10:00:00 GMT';
    cuts.clear();
    ranges.clear();
    status = null;
    hold = null;
    dir = await Directory.systemTemp.createTemp('downloads-');
    addTearDown(() => dir.delete(recursive: true));
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      final range = request.headers.value('range');
      ranges.add(range);
      final response = request.response;
      if (status case final int code) {
        response.statusCode = code;
        return response.close();
      }
      var from = 0;
      if (range != null && request.headers.value('if-range') == modified) {
        from = int.parse(RegExp(r'\d+').firstMatch(range)![0]!);
        response.statusCode = 206;
        response.headers.set(
          'content-range',
          'bytes $from-${file.length - 1}/${file.length}',
        );
      }
      final rest = file.sublist(from);
      response
        ..headers.set('last-modified', modified)
        ..contentLength = rest.length;
      if (cuts.isNotEmpty) {
        final socket = await response.detachSocket();
        socket.add(rest.sublist(0, cuts.removeAt(0)));
        await socket.flush();
        socket.destroy();
        return;
      }
      if (hold case final hold?) {
        response.add(rest.sublist(0, rest.length ~/ 2));
        await response.flush();
        await hold.future;
        response.add(rest.sublist(rest.length ~/ 2));
      } else {
        response.add(rest);
      }
      await response.close().catchError((Object _) {});
    });
    engine = DioDownloadEngine(
      wait: (_) => const Duration(milliseconds: 5),
      sayEvery: Duration.zero,
    );
    events = [];
    engine.events.listen(events.add);
  });

  DownloadRequest request([String id = 'a']) => DownloadRequest(
    id: id,
    title: id,
    url: Uri.parse('http://127.0.0.1:${server.port}/$id'),
    headers: const {'Authorization': 'token'},
    target: File('${dir.path}/$id/media.mkv').uri,
  );
  File target([String id = 'a']) => File('${dir.path}/$id/media.mkv');

  Future<T> next<T extends DownloadEvent>([String id = 'a']) async =>
      await engine.events
              .firstWhere((e) => e is T && e.id == id)
              .timeout(const Duration(seconds: 10))
          as T;

  test('brings the file, and leaves nothing beside it', () async {
    final done = next<DownloadFinished>();
    await engine.download(request());
    await done;
    expect(target().readAsBytesSync(), file);
    expect(target().parent.listSync(), hasLength(1));
    expect(await engine.active(), isEmpty);
    final last = events.whereType<DownloadProgressed>().last;
    expect((last.received, last.total), (file.length, file.length));
  });

  test('a cut connection: the rest only, and the file is whole', () async {
    cuts.addAll([100000, 50000]);
    final done = next<DownloadFinished>();
    await engine.download(request());
    await done;
    expect(ranges, [null, 'bytes=100000-', 'bytes=150000-']);
    expect(target().readAsBytesSync(), file);
  });

  test('the file changed on the server meanwhile: from the start', () async {
    hold = Completer();
    final started = next<DownloadProgressed>();
    await engine.download(request());
    await started;
    await engine.events.firstWhere(
      (e) => e is DownloadProgressed && e.received > 0,
    );
    await engine.pause('a');
    hold = null;
    file = bytes(200000, 7);
    modified = 'Thu, 31 Dec 2026 10:00:00 GMT';
    final done = next<DownloadFinished>();
    await engine.download(request());
    await done;
    expect(ranges.last, isNotNull);
    expect(target().readAsBytesSync(), file);
  });

  test('paused, it goes on from there, in another run too', () async {
    hold = Completer();
    await engine.download(request());
    await engine.events.firstWhere(
      (e) => e is DownloadProgressed && e.received > 0,
    );
    await engine.pause('a');
    expect(await engine.active(), isEmpty);
    expect(target().existsSync(), isFalse);
    hold = null;

    engine = DioDownloadEngine(sayEvery: Duration.zero);
    final done = next<DownloadFinished>();
    await engine.download(request());
    await done;
    expect(ranges.last, 'bytes=150000-');
    expect(target().readAsBytesSync(), file);
  });

  test('what the server refuses is not tried again', () async {
    for (final (code, problem) in [
      (403, DownloadProblem.refused),
      (400, DownloadProblem.refused),
      (404, DownloadProblem.gone),
    ]) {
      ranges.clear();
      status = code;
      final failed = next<DownloadFailed>();
      await engine.download(request());
      expect((await failed).problem, problem);
      expect(ranges, hasLength(1));
      await pumpEventQueue();
    }
  });

  test('a server in trouble is tried again', () async {
    status = 503;
    await engine.download(request());
    await engine.events.where((e) => e is DownloadWaiting).take(2).last;
    status = null;
    await next<DownloadFinished>();
    expect(target().readAsBytesSync(), file);
  });

  test('two at a time; the third waits its turn', () async {
    hold = Completer();
    for (final id in ['a', 'b', 'c']) {
      await engine.download(request(id));
    }
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(ranges, hasLength(2));
    expect(await engine.active(), {'a', 'b', 'c'});
    final third = next<DownloadFinished>('c');
    hold!.complete();
    await third;
    expect(target('c').readAsBytesSync(), file);
  });
}
