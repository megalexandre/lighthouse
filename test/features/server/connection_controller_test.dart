import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/client_info.dart';
import 'package:lighthouse/app.dart';
import 'package:lighthouse/features/auth/application/auth_controller.dart';
import 'package:lighthouse/features/auth/data/session_client.dart';
import 'package:lighthouse/features/auth/data/session_store.dart';
import 'package:lighthouse/features/library/application/library_providers.dart';
import 'package:lighthouse/features/offline/application/watch_log_controller.dart';
import 'package:lighthouse/features/offline/data/watch_log.dart';
import 'package:lighthouse/features/server/application/connection_controller.dart';
import 'package:lighthouse/features/server/application/reload.dart';

import '../../support/fake_http.dart';
import '../../support/fakes.dart';

void main() {
  test('retry delays: 1, 2, 4... up to 30 s', () {
    expect(
      [for (var i = 0; i < 8; i++) retryDelay(i).inSeconds],
      [1, 2, 4, 8, 16, 30, 30, 30],
    );
  });

  group('the controller', () {
    late TestApp app;

    ProviderContainer start() {
      app = TestApp()
        ..signIn()
        ..serverUp = false;
      app.store.values[SessionStore.serverKey] = jsonEncode(
        testServer.toJson(),
      );
      return ProviderContainer.test(
        overrides: app.overrides,
        retry: noAutomaticRetry,
      )..listen(reloadAfterOutageProvider, (_, _) {});
    }

    test('down: tries again, slower and slower; up: online, reloads', () {
      fakeAsync((clock) {
        final c = start();
        c.read(authControllerProvider.future);
        clock.flushMicrotasks();
        var views = 0;
        c.listen(userViewsProvider, (_, _) => views++);
        clock.flushMicrotasks();
        final connection = c.read(connectionProvider.notifier);

        connection.report(reachable: false);
        expect(
          c.read(connectionProvider).reachable,
          isTrue,
          reason: 'not before a probe agrees',
        );
        clock.flushMicrotasks();
        expect(app.pings, [testUrl]);
        expect(c.read(connectionProvider).reachable, isFalse);
        clock.elapse(const Duration(seconds: 1));
        expect(app.pings, hasLength(2));
        clock.elapse(const Duration(seconds: 1));
        expect(app.pings, hasLength(2)); // next after 2 s
        clock.elapse(const Duration(seconds: 1));
        expect(app.pings, hasLength(3));
        expect(c.read(connectionProvider).attempts, 2);

        app.serverUp = true;
        clock.elapse(const Duration(seconds: 4));
        expect(app.pings, hasLength(4));
        expect(c.read(connectionProvider).reachable, isTrue);
        clock.flushMicrotasks();
        expect(views, greaterThan(0), reason: 'the home rows reload');

        // No more tries once back.
        clock.elapse(const Duration(minutes: 1));
        expect(app.pings, hasLength(4));
      });
    });

    test('back at another address: calls and the next start go there', () {
      fakeAsync((clock) {
        final c = start();
        c.read(authControllerProvider.future);
        clock.flushMicrotasks();
        final away = testServer.copyWith(
          url: 'https://jellyfin.example.com',
          addresses: ['fedora.local', 'jellyfin.example.com'],
        );
        c.read(connectionProvider.notifier).report(reachable: false);
        clock.flushMicrotasks();
        expect(c.read(connectionProvider).reachable, isFalse);
        app
          ..serverUp = true
          ..serverMovedTo = away;
        clock.elapse(const Duration(seconds: 1));
        clock.flushMicrotasks();

        expect(c.read(connectionProvider).reachable, isTrue);
        final auth = c.read(authControllerProvider).value!;
        expect(auth.session!.server, away);
        expect(auth.server, away);
        expect(app.store.values[SessionStore.sessionKey], contains(away.url));
      });
    });

    test('an answer from any call ends it, without waiting', () {
      fakeAsync((clock) {
        final c = start();
        c.read(authControllerProvider.future);
        clock.flushMicrotasks();
        final connection = c.read(connectionProvider.notifier)
          ..report(reachable: false);
        clock.flushMicrotasks();
        expect(c.read(connectionProvider).reachable, isFalse);
        connection.report(reachable: true);
        expect(c.read(connectionProvider).reachable, isTrue);
        clock.elapse(const Duration(minutes: 1));
        expect(app.pings, hasLength(1), reason: 'only the first probe');
      });
    });

    test('a call gets no answer but the server does: no banner', () {
      fakeAsync((clock) {
        final c = start();
        c.read(authControllerProvider.future);
        clock.flushMicrotasks();
        var views = 0;
        c.listen(userViewsProvider, (_, _) => views++);
        clock.flushMicrotasks();
        views = 0;
        app.serverUp = true;

        c.read(connectionProvider.notifier).report(reachable: false);
        clock.flushMicrotasks();

        expect(app.pings, [testUrl]);
        expect(c.read(connectionProvider).reachable, isTrue);
        expect(views, 0, reason: 'nothing to reload');
        clock.elapse(const Duration(minutes: 1));
        expect(app.pings, hasLength(1));
      });
    });

    test('the probe finds nothing, but a call answered meanwhile', () {
      fakeAsync((clock) {
        final c = start();
        c.read(authControllerProvider.future);
        clock.flushMicrotasks();
        c.read(connectionProvider.notifier)
          ..report(reachable: false)
          ..report(reachable: true);
        clock.flushMicrotasks();
        expect(app.pings, hasLength(1));
        expect(c.read(connectionProvider).reachable, isTrue);
      });
    });

    test('many calls failing at once: one probe', () {
      fakeAsync((clock) {
        final c = start();
        c.read(authControllerProvider.future);
        clock.flushMicrotasks();
        c.read(connectionProvider.notifier)
          ..report(reachable: false)
          ..report(reachable: false)
          ..report(reachable: false);
        clock.flushMicrotasks();
        expect(app.pings, hasLength(1));
        expect(c.read(connectionProvider).reachable, isFalse);
      });
    });

    test('one call failing while later ones got answers: still online', () {
      fakeAsync((clock) {
        final c = start();
        final sent = DateTime.now().subtract(const Duration(seconds: 1));
        c.read(connectionProvider.notifier)
          ..report(reachable: true)
          ..report(reachable: false, sentAt: sent);
        expect(c.read(connectionProvider).reachable, isTrue);
        clock.elapse(const Duration(minutes: 1));
        expect(app.pings, isEmpty);
      });
    });

    test('stuck calls with answers in between: still online', () {
      fakeAsync((clock) {
        final c = start();
        c.read(authControllerProvider.future);
        clock.flushMicrotasks();
        final sent = DateTime.now().subtract(const Duration(seconds: 1));
        c.read(connectionProvider.notifier)
          ..report(reachable: true)
          ..report(reachable: false, sentAt: sent)
          ..report(reachable: true)
          ..report(reachable: false, sentAt: sent);
        clock.flushMicrotasks();
        expect(app.pings, isEmpty);
        expect(c.read(connectionProvider).reachable, isTrue);
      });
    });

    test('calls in flight when the server goes away all fail: offline', () {
      fakeAsync((clock) {
        final c = start();
        c.read(authControllerProvider.future);
        clock.flushMicrotasks();
        final sent = DateTime.now().subtract(const Duration(seconds: 1));
        c.read(connectionProvider.notifier)
          ..report(reachable: true)
          ..report(reachable: false, sentAt: sent)
          ..report(reachable: false, sentAt: sent)
          ..report(reachable: false, sentAt: sent);
        clock.flushMicrotasks();
        expect(app.pings, hasLength(1));
        expect(c.read(connectionProvider).reachable, isFalse);
      });
    });

    test('a call failing after the last answer: offline', () {
      fakeAsync((clock) {
        final c = start();
        c.read(authControllerProvider.future);
        clock.flushMicrotasks();
        c.read(connectionProvider.notifier)
          ..report(reachable: true)
          ..report(
            reachable: false,
            sentAt: DateTime.now().add(const Duration(milliseconds: 1)),
          );
        clock.flushMicrotasks();
        expect(c.read(connectionProvider).reachable, isFalse);
      });
    });

    test('opened without the server: offline at once, and trying', () {
      fakeAsync((clock) {
        final c = start();
        c.read(authControllerProvider.future);
        clock.flushMicrotasks();
        c.read(connectionProvider.notifier).startedAway();
        expect(c.read(connectionProvider).reachable, isFalse);
        expect(app.pings, isEmpty);
        app.serverUp = true;
        clock.elapse(const Duration(seconds: 1));
        expect(c.read(connectionProvider).reachable, isTrue);
      });
    });

    test('Retry now tries at once', () {
      fakeAsync((clock) {
        final c = start();
        c.read(authControllerProvider.future);
        clock.flushMicrotasks();
        final connection = c.read(connectionProvider.notifier)
          ..report(reachable: false);
        clock.flushMicrotasks();
        expect(c.read(connectionProvider).reachable, isFalse);
        app.serverUp = true;
        connection.retryNow();
        clock.flushMicrotasks();
        expect(app.pings, hasLength(2));
        expect(c.read(connectionProvider).reachable, isTrue);
      });
    });

    test('a place not sent while the server was there: sent', () {
      fakeAsync((clock) {
        final c = start();
        c.read(authControllerProvider.future);
        clock.flushMicrotasks();
        final kept = WatchChange(at: DateTime(2026, 12, 31), position: 42);
        app.serverUp = true;
        c.read(connectionProvider.notifier).report(reachable: false);
        c.read(watchLogProvider.notifier).keep('movie-1', kept);
        clock.flushMicrotasks();
        expect(c.read(connectionProvider).reachable, isTrue);
        expect(app.watch.sent, [('movie-1', kept)]);
        expect(c.read(watchLogProvider).value!.changes, isEmpty);
      });
    });

    test('places kept while down are sent when it is back', () {
      fakeAsync((clock) {
        final c = start();
        c.read(authControllerProvider.future);
        clock.flushMicrotasks();
        final kept = WatchChange(at: DateTime(2026, 12, 31), position: 42);
        c.read(watchLogProvider.notifier).keep('movie-1', kept);
        c.read(connectionProvider.notifier).report(reachable: false);
        app.serverUp = true;
        clock.elapse(const Duration(seconds: 1));
        clock.flushMicrotasks();
        expect(app.watch.sent, [('movie-1', kept)]);
        expect(c.read(watchLogProvider).value!.changes, isEmpty);
      });
    });
  });

  group('SessionClient tells whether the server answered', () {
    Future<List<bool>> after(int status) async {
      final seen = <bool>[];
      final client = SessionClient(
        testSession,
        () async => const ClientInfo(deviceId: 'd', device: 'pc'),
        onUnauthorized: () {},
        onReachability: ({required reachable, sentAt}) => seen.add(reachable),
        adapter: FakeAdapter((_) async => json({}, status: status)),
      );
      try {
        await client.call((api) => api.getJson('/x', (j) => j));
      } on Object {
        // the outcome is what was reported
      }
      return seen;
    }

    test('200, 401, 500: it answered', () async {
      expect(await after(200), [true]);
      expect(await after(401), [true]);
      expect(await after(500), [true]);
    });

    test('no answer in a while: suspected away, before the call fails', () {
      fakeAsync((clock) {
        final seen = <bool>[];
        final answer = Completer<ResponseBody>();
        final client = SessionClient(
          testSession,
          () async => const ClientInfo(deviceId: 'd', device: 'pc'),
          onUnauthorized: () {},
          onReachability: ({required reachable, sentAt}) => seen.add(reachable),
          adapter: FakeAdapter((_) => answer.future),
        );
        unawaited(client.call((api) => api.getJson('/x', (j) => j)));
        clock.elapse(const Duration(seconds: 3));
        expect(seen, isEmpty);
        clock.elapse(const Duration(seconds: 1));
        expect(seen, [false]);
        answer.complete(json({}));
        clock.elapse(const Duration(seconds: 1));
        expect(seen, [false, true]);
      });
    });

    test('nothing listening: it did not', () async {
      final seen = <bool>[];
      final client = SessionClient(
        testSession.copyWith(
          server: testServer.copyWith(url: 'http://127.0.0.1:9'),
        ),
        () async => const ClientInfo(deviceId: 'd', device: 'pc'),
        onUnauthorized: () {},
        onReachability: ({required reachable, sentAt}) => seen.add(reachable),
      );
      await expectLater(
        client.call((api) => api.getJson('/x', (j) => j)),
        throwsA(anything),
      );
      expect(seen, [false]);
    });
  });
}
