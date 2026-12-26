// The probe against a real local server that sends at a set speed.
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/client_info.dart';
import 'package:lighthouse/features/auth/data/session.dart';
import 'package:lighthouse/features/server/data/server_info.dart';
import 'package:lighthouse/features/streaming/data/network_probe.dart';

void main() {
  late HttpServer server;
  late JellyfinNetworkProbe probe;
  final asked = <int>[];
  final answered = <bool>[];

  /// Bytes a second.
  late int speed;
  late int status;

  Future<void> answer(HttpRequest request) async {
    final size = int.parse(request.uri.queryParameters['size']!);
    asked.add(size);
    final response = request.response
      ..statusCode = status
      ..contentLength = size
      ..bufferOutput = false;
    try {
      final clock = Stopwatch()..start();
      for (var sent = 0; sent < size;) {
        final due = (clock.elapsedMicroseconds * speed ~/ 1000000 + 10000)
            .clamp(0, size);
        if (due > sent) {
          response.add(List.filled(due - sent, 7));
          await response.flush();
          sent = due;
        }
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      await response.close();
    } on Object {
      // The probe had seen enough.
    }
  }

  setUp(() async {
    asked.clear();
    answered.clear();
    status = 200;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) => unawaited(answer(request)));
    probe = JellyfinNetworkProbe(
      Session(
        server: ServerInfo(
          id: 'server',
          name: 'Test',
          version: '12.4.0',
          url: 'http://127.0.0.1:${server.port}',
        ),
        userId: 'user',
        userName: 'user',
        token: 'token',
      ),
      () async => const ClientInfo(deviceId: 'probe-tests', device: 'tests'),
      onUnauthorized: () {},
      onReachability: ({required reachable, sentAt}) => answered.add(reachable),
    );
  });
  tearDown(() => server.close(force: true));

  test('one short download is enough on a slow network', () async {
    speed = 1000000;
    final measured = await probe.measure();
    expect(measured!.bitsPerSecond, inInclusiveRange(6000000, 10000000));
    expect(asked, [500000]);
  });

  test('a faster one gets a longer download', () async {
    speed = 5000000;
    final measured = await probe.measure();
    expect(measured!.bitsPerSecond, inInclusiveRange(28000000, 50000000));
    expect(asked, isNot([500000]));
  });

  test('a very slow one is judged by what came in two seconds', () async {
    speed = 50000;
    final clock = Stopwatch()..start();
    final measured = await probe.measure();
    expect(measured!.bitsPerSecond, inInclusiveRange(250000, 550000));
    expect(clock.elapsed, lessThan(const Duration(seconds: 4)));
    // Cut short by the app: the server is still there.
    expect(answered, [true]);
  });

  test('a server that refuses, or is gone: null, no error', () async {
    speed = 5000000;
    status = 500;
    expect(await probe.measure(), isNull);
    await server.close(force: true);
    expect(await probe.measure(), isNull);
  });
}
