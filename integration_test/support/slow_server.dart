import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

/// Serves [bytes] at any path, at [bitsPerSecond] a connection: a network
/// slower than the one to the test server.
class SlowServer {
  SlowServer._(this._server, this.bytes, this.bitsPerSecond) {
    _server.listen((request) => unawaited(_answer(request)));
  }

  static Future<SlowServer> start(
    List<int> bytes, {
    required int bitsPerSecond,
  }) async => SlowServer._(
    await HttpServer.bind(InternetAddress.loopbackIPv4, 0),
    bytes,
    bitsPerSecond,
  );

  final HttpServer _server;
  final List<int> bytes;
  final int bitsPerSecond;

  Uri get url => Uri.parse('http://127.0.0.1:${_server.port}/movie.mkv');

  Future<void> stop() => _server.close(force: true);

  Future<void> _answer(HttpRequest request) async {
    final range = RegExp(r'bytes=(\d+)-')
        .firstMatch(request.headers.value(HttpHeaders.rangeHeader) ?? '');
    final from = range == null ? 0 : int.parse(range[1]!);
    final response = request.response
      ..bufferOutput = false
      ..contentLength = bytes.length - from
      ..headers.set(HttpHeaders.acceptRangesHeader, 'bytes');
    if (range != null) {
      response
        ..statusCode = HttpStatus.partialContent
        ..headers.set(
          HttpHeaders.contentRangeHeader,
          'bytes $from-${bytes.length - 1}/${bytes.length}',
        );
    }
    try {
      final clock = Stopwatch()..start();
      for (var at = from; at < bytes.length;) {
        final due = from + clock.elapsedMicroseconds * bitsPerSecond ~/ 8000000;
        final to = math.min(due, bytes.length);
        if (to > at) {
          response.add(bytes.sublist(at, to));
          await response.flush();
          at = to;
        }
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      await response.close();
    } on Object {
      // The player went elsewhere in the file, or away.
    }
  }
}
