import 'dart:async';
import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/core/failure.dart';
import 'package:lighthouse/features/auth/application/auth_controller.dart';
import 'package:lighthouse/features/auth/data/session_store.dart';
import 'package:lighthouse/features/server/application/connection_controller.dart';

import '../../support/fakes.dart';

void main() {
  late TestApp app;

  setUp(() => app = TestApp());

  void storeSession() => app.store.values[SessionStore.sessionKey] = jsonEncode(
    testSession.toJson(),
  );

  Future<AuthState> start() =>
      app.container().read(authControllerProvider.future);

  group('startup', () {
    test('nothing stored: no server, signed out', () async {
      final state = await start();
      expect(state.server, isNull);
      expect(state.signedIn, isFalse);
    });

    test('a valid stored session is restored', () async {
      storeSession();
      final state = await start();
      expect(state.session, testSession);
      expect(state.server, testServer);
    });

    test('a revoked session is dropped, the server is kept', () async {
      storeSession();
      app.auth.checkFailure = const Unauthorized();
      final state = await start();
      expect(state.signedIn, isFalse);
      expect(state.server, testServer);
      expect(state.signedOut, SignOutReason.expired);
      expect(app.store.values, isNot(contains(SessionStore.sessionKey)));
    });

    test('server unreachable: stays signed in (offline start)', () async {
      storeSession();
      app.auth.checkFailure = const ServerUnreachable(testUrl);
      expect((await start()).session, testSession);
    });

    test('a server that never answers: opens without it after 5 s', () {
      fakeAsync((clock) {
        storeSession();
        app.auth.checkGate = Completer<void>();
        final c = app.container();
        c.listen(authControllerProvider, (_, _) {});
        clock.elapse(const Duration(seconds: 4));
        expect(c.read(authControllerProvider).value, isNull);
        clock.elapse(const Duration(seconds: 1));
        expect(c.read(authControllerProvider).value!.session, testSession);
        expect(c.read(connectionProvider).reachable, isFalse);
      });
    });

    group('a server with a fallback address', () {
      const away = 'https://jellyfin.example.com';
      final stored = testSession.copyWith(
        server: testServer.copyWith(
          url: away,
          addresses: ['fedora.local', away],
        ),
      );
      final atHome = stored.server.copyWith(url: 'http://fedora.local:8096');

      setUp(() {
        app.store.values[SessionStore.sessionKey] = jsonEncode(stored.toJson());
      });

      test('starts at the preferred address when it answers', () async {
        app.servers.answers['fedora.local'] = atHome;
        final state = await start();
        expect(state.session!.server.url, atHome.url);
        expect(state.server!.url, atHome.url);
        expect(
          app.store.values[SessionStore.sessionKey],
          contains(atHome.url),
          reason: 'the next start begins there',
        );
      });

      test('nothing answers: stays where it was', () async {
        app.servers.probeFailure = const ServerUnreachable('x');
        final state = await start();
        expect(state.session, stored);
      });
    });

    group('served by the Jellyfin plugin', () {
      setUp(() => app.pageServer = testUrl);

      test('starts on that server, at its login', () async {
        final state = await start();
        expect(state.server, testServer);
        expect(state.signedIn, isFalse);
        expect(app.servers.probed, [testUrl]);
        expect(
          app.store.values,
          contains(SessionStore.serverKey),
          reason: 'as if typed on the connect screen',
        );
      });

      test('a server already chosen comes first', () async {
        storeSession();
        final state = await start();
        expect(state.session, testSession);
        expect(app.servers.probed, isNot(contains(testUrl)));
      });

      test('it does not answer: the connect screen', () async {
        app.servers.probeFailure = const ServerUnreachable(testUrl);
        final state = await start();
        expect(state.server, isNull);
        expect(app.store.values, isNot(contains(SessionStore.serverKey)));
      });
    });

    test('unreadable stored data counts as signed out', () async {
      app.store.values[SessionStore.sessionKey] = '{not json';
      expect((await start()).signedIn, isFalse);
    });
  });

  test('connect, login and logout', () async {
    final container = app.container();
    final auth = container.read(authControllerProvider.notifier);
    await container.read(authControllerProvider.future);

    await auth.connect('jellyfin.test:8096');
    expect(container.read(authControllerProvider).value!.server, testServer);
    expect(app.store.values, contains(SessionStore.serverKey));

    await auth.login('alice', 'secret');
    expect(container.read(authControllerProvider).value!.session, testSession);
    expect(app.store.values, contains(SessionStore.sessionKey));

    await auth.logout();
    final after = container.read(authControllerProvider).value!;
    expect(after.signedIn, isFalse);
    expect(after.server, testServer, reason: 'login screen keeps the server');
    expect(after.signedOut, SignOutReason.user);
    expect(app.auth.loggedOut, [testSession]);
    expect(app.store.values, isNot(contains(SessionStore.sessionKey)));

    await auth.login('alice', 'secret');
    expect(
      container.read(authControllerProvider).value!.signedOut,
      isNull,
      reason: 'the notice is gone once signed in again',
    );
  });

  test('connect with a fallback keeps both addresses', () async {
    final container = app.container();
    final auth = container.read(authControllerProvider.notifier);
    await container.read(authControllerProvider.future);

    await auth.connect(' fedora.local ', fallback: 'jellyfin.example.com');
    final server = container.read(authControllerProvider).value!.server!;
    expect(server.addresses, ['fedora.local', 'jellyfin.example.com']);
    expect(app.servers.probed, ['fedora.local', 'jellyfin.example.com']);

    await auth.connect('fedora.local', fallback: '  ');
    expect(
      container.read(authControllerProvider).value!.server!.addresses,
      isEmpty,
      reason: 'a blank fallback is none',
    );
  });

  test('wrong password leaves the state unchanged', () async {
    final container = app.container();
    final auth = container.read(authControllerProvider.notifier);
    await container.read(authControllerProvider.future);
    await auth.connect('x');

    await expectLater(
      auth.login('alice', 'nope'),
      throwsA(isA<Unauthorized>()),
    );
    expect(container.read(authControllerProvider).value!.signedIn, isFalse);
  });

  test('logout works even when the server cannot be told', () async {
    storeSession();
    app.auth.logoutFailure = const ServerUnreachable(testUrl);
    final container = app.container();
    await container.read(authControllerProvider.future);

    await container.read(authControllerProvider.notifier).logout();
    expect(container.read(authControllerProvider).value!.signedIn, isFalse);
    expect(app.store.values, isNot(contains(SessionStore.sessionKey)));
  });

  test('logout does not wait for a slow server', () async {
    storeSession();
    final answer = Completer<void>();
    app.auth.logoutAnswer = answer.future;
    final container = app.container();
    await container.read(authControllerProvider.future);

    await container.read(authControllerProvider.notifier).logout();
    expect(container.read(authControllerProvider).value!.signedIn, isFalse);
    expect(app.store.values, isNot(contains(SessionStore.sessionKey)));
    expect(app.auth.loggedOut, [testSession], reason: 'told, not awaited');
    answer.complete();
  });

  test('the app closing while the server is told about a logout: no error, '
      'and the session is still dropped here', () async {
    storeSession();
    final answer = Completer<void>();
    app.auth.logoutAnswer = answer.future;
    final container = app.container();
    await container.read(authControllerProvider.future);

    final logout = container.read(authControllerProvider.notifier).logout();
    container.dispose();
    answer.complete();

    await expectLater(logout, completes);
    expect(app.store.values, isNot(contains(SessionStore.sessionKey)));
  });

  test('an expired session signs out locally and keeps the server', () async {
    storeSession();
    final container = app.container();
    await container.read(authControllerProvider.future);

    await container.read(authControllerProvider.notifier).sessionExpired();
    final state = container.read(authControllerProvider).value!;
    expect(state.signedIn, isFalse);
    expect(state.server, testServer);
    expect(state.signedOut, SignOutReason.expired);
    expect(app.store.values, isNot(contains(SessionStore.sessionKey)));
    expect(app.auth.loggedOut, isEmpty); // the token is already dead
  });
}
