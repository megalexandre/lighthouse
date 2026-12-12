import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/dns_cache.dart';

final home = InternetAddress('192.168.1.10');
final moved = InternetAddress('192.168.1.20');

void main() {
  group('DnsCache', () {
    late List<String> asked;
    late Future<List<InternetAddress>> Function(String host) answer;
    late DateTime now;
    late DnsCache dns;

    setUp(() {
      asked = [];
      answer = (_) async => [home];
      now = DateTime(2026, 12, 8);
      dns = DnsCache(
        lookup: (host) {
          asked.add(host);
          return answer(host);
        },
        now: () => now,
      );
    });

    test('an address is itself, without asking', () async {
      expect(await dns.resolve('10.0.0.5'), [InternetAddress('10.0.0.5')]);
      expect(await dns.resolve('::1'), [InternetAddress.loopbackIPv6]);
      expect(asked, isEmpty);
    });

    test('an answer is used again while fresh, then asked again', () async {
      expect(await dns.resolve('jellyfin.test'), [home]);
      now = now.add(const Duration(minutes: 4));
      expect(await dns.resolve('jellyfin.test'), [home]);
      expect(asked, hasLength(1));

      now = now.add(const Duration(minutes: 2));
      answer = (_) async => [moved];
      expect(await dns.resolve('jellyfin.test'), [moved]);
      expect(asked, hasLength(2));
    });

    test('the DNS failing: the last answer', () async {
      await dns.resolve('jellyfin.test');
      now = now.add(const Duration(minutes: 6));
      answer = (host) async => throw SocketException('no answer for $host');
      expect(await dns.resolve('jellyfin.test'), [home]);
    });

    test('the DNS slow: the last answer, after 3 s', () {
      fakeAsync((clock) {
        dns.resolve('jellyfin.test');
        clock.flushMicrotasks();
        now = now.add(const Duration(minutes: 6));
        answer = (_) => Completer<List<InternetAddress>>().future;

        List<InternetAddress>? got;
        dns.resolve('jellyfin.test').then((a) => got = a);
        clock.elapse(const Duration(seconds: 2));
        expect(got, isNull);
        clock.elapse(const Duration(seconds: 1));
        expect(got, [home]);
      });
    });

    test('no earlier answer: the failure goes through', () async {
      answer = (_) async => throw const SocketException('no answer');
      await expectLater(
        dns.resolve('jellyfin.test'),
        throwsA(isA<SocketException>()),
      );
      // Not kept: the next connection asks again.
      answer = (_) async => [home];
      expect(await dns.resolve('jellyfin.test'), [home]);
      expect(asked, hasLength(2));
    });

    test('an empty answer is a failure', () async {
      answer = (_) async => [];
      await expectLater(
        dns.resolve('jellyfin.test'),
        throwsA(isA<SocketException>()),
      );
    });

    test('many connections at once: one question', () async {
      final waiting = Completer<List<InternetAddress>>();
      answer = (_) => waiting.future;
      final all = Future.wait([
        for (var i = 0; i < 5; i++) dns.resolve('jellyfin.test'),
      ]);
      waiting.complete([home]);
      expect(await all, everyElement([home]));
      expect(asked, hasLength(1));
    });

    test(
      'expired (its address failed): asked again, last as fallback',
      () async {
        await dns.resolve('jellyfin.test');
        dns.expire('jellyfin.test');
        answer = (_) async => [moved];
        expect(await dns.resolve('jellyfin.test'), [moved]);
        expect(asked, hasLength(2));

        dns.expire('jellyfin.test');
        answer = (_) async => throw const SocketException('no answer');
        expect(await dns.resolve('jellyfin.test'), [moved]);
      },
    );
  });

  group('connectThrough', () {
    late HttpServer server;
    late List<String> asked;
    late HttpClient http;
    late DnsCache dns;

    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) {
        request.response
          ..write('ok ${request.headers.host}')
          ..close();
      });
      asked = [];
      dns = DnsCache(
        lookup: (host) async {
          asked.add(host);
          return [InternetAddress.loopbackIPv4];
        },
      );
      http = HttpClient()
        ..connectionFactory = (uri, _, _) async => connectThrough(dns, uri);
    });

    tearDown(() async {
      http.close(force: true);
      await server.close(force: true);
    });

    Future<String> get(int port) async {
      final request = await http.getUrl(
        Uri.parse('http://jellyfin.test:$port/'),
      );
      final response = await request.close();
      return response.transform(utf8.decoder).join();
    }

    test('connects to the cached address, with the host name kept', () async {
      expect(await get(server.port), 'ok jellyfin.test');
      expect(await get(server.port), startsWith('ok'));
      expect(asked, ['jellyfin.test']);
    });

    test('a refused connection asks the DNS again next time', () async {
      final closed = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = closed.port;
      await closed.close();

      await expectLater(get(port), throwsA(isA<SocketException>()));
      expect(await get(server.port), startsWith('ok'));
      expect(asked, hasLength(2));
    });

    test('the client timeout covers the lookup and cancels it', () async {
      final never = Completer<List<InternetAddress>>();
      dns = DnsCache(lookup: (_) => never.future);
      http.connectionTimeout = const Duration(milliseconds: 50);
      await expectLater(get(server.port), throwsA(isA<SocketException>()));
    });
  });
}
