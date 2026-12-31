import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/models/server_configuration.dart';
import 'package:lighthouse/api/models/user_item_data_dto.dart';
import 'package:lighthouse/core/failure.dart';
import 'package:lighthouse/features/auth/application/auth_controller.dart';
import 'package:lighthouse/features/auth/data/session_store.dart';
import 'package:lighthouse/features/downloads/application/downloads_controller.dart';
import 'package:lighthouse/features/offline/application/watch_log_controller.dart';
import 'package:lighthouse/features/offline/data/watch_log.dart';
import 'package:lighthouse/features/server/application/connection_controller.dart';

import '../../support/fakes.dart';

void main() {
  const movie = TestItems.testMovie;
  const minute = 60 * 10000000;
  final at = DateTime(2026, 12, 31, 20);
  const down = ServerUnreachable(testUrl);
  late TestApp app;

  setUp(
    () => app = TestApp()
      ..signIn()
      ..serverUp = false,
  );

  /// Keeps [movie] on the device, as an earlier run left it.
  Future<void> keepMovie() async {
    final download = await app.downloadSource.describe(movie.id);
    await app.downloads.save(
      download.copyWith(stage: .done, prepared: true, size: 1),
    );
    app.downloads.files['${movie.id}/${download.fileName}'] = 1;
  }

  Future<ProviderContainer> start({bool away = false}) async {
    final c = app.container();
    await c.read(authControllerProvider.future);
    await c.read(downloadsProvider.future);
    c.listen(watchLogProvider, (_, _) {});
    await c.read(watchLogProvider.future);
    if (away) c.read(connectionProvider.notifier).startedAway();
    return c;
  }

  Map<String, WatchChange> waiting(ProviderContainer c) =>
      c.read(watchLogProvider).value!.changes;

  test('what was kept is there after a restart, and then goes', () async {
    final change = WatchChange(at: at, position: 10 * minute);
    final first = await start(away: true);
    await first.read(watchLogProvider.notifier).keep(movie.id, change);
    await first.read(watchLogProvider.notifier).sync();
    expect(app.watch.sent, isEmpty, reason: 'the server is away');

    final second = await start();
    expect(waiting(second), {movie.id: change});
    await second.read(watchLogProvider.notifier).sync();
    expect(app.watch.sent, [(movie.id, change)]);
    expect(waiting(second), isEmpty);
    expect(waiting(await start()), isEmpty);
  });

  test('a newer place on the server stays', () async {
    app.watch.has[movie.id] = UserItemDataDto(
      playbackPositionTicks: 50 * minute,
      lastPlayedDate: at.add(const Duration(minutes: 1)),
    );
    final c = await start();
    final log = c.read(watchLogProvider.notifier);
    await log.keep(movie.id, WatchChange(at: at, position: 10 * minute));
    await log.sync();
    expect(app.watch.sent, isEmpty);
    expect(waiting(c), isEmpty);
  });

  test('watched goes even so', () async {
    final newer = at.add(const Duration(minutes: 1));
    app.watch.has[movie.id] = UserItemDataDto(lastPlayedDate: newer);
    final c = await start();
    final log = c.read(watchLogProvider.notifier);
    await log.keep(movie.id, WatchChange(at: at, position: 0, played: true));
    await log.sync();
    expect(app.watch.sent.single.$2, WatchChange(at: newer, played: true));
  });

  test('the place kept follows the server’s own rules', () async {
    final c = await start();
    final log = c.read(watchLogProvider.notifier);
    await log.keepPlace(movie, 2 * minute); // of 92
    expect(waiting(c)[movie.id]!.position, 0);
    await log.keepPlace(movie, 91 * minute);
    expect(waiting(c)[movie.id]!.played, isTrue);
  });

  test('rules asked for with no answer are asked for again', () async {
    await keepMovie();
    app.watch.rules = const ServerConfiguration(minResumePct: 1);
    app.watch.failure = down;
    final c = await start();
    final log = c.read(watchLogProvider.notifier);
    await log.sync();
    expect(c.read(watchLogProvider).value!.limits.minResumePct, 5);
    app.watch.failure = null;
    await log.sync();
    expect(c.read(watchLogProvider).value!.limits.minResumePct, 1);
  });

  test('one the server refuses waits; the others go', () async {
    app.watch.refused[movie.id] = const ServerError('500', statusCode: 500);
    final c = await start();
    final log = c.read(watchLogProvider.notifier);
    await log.keep(movie.id, WatchChange(at: at, position: 1));
    await log.keep('movie-2', WatchChange(at: at, position: 2));
    await log.sync();
    expect([for (final (id, _) in app.watch.sent) id], ['movie-2']);
    expect(waiting(c).keys, [movie.id]);
  });

  test('what the server no longer has is dropped', () async {
    app.watch.gone.add(movie.id);
    final c = await start();
    final log = c.read(watchLogProvider.notifier);
    await log.keep(movie.id, WatchChange(at: at, position: 1));
    await log.sync();
    expect(app.watch.sent, isEmpty);
    expect(waiting(c), isEmpty);
  });

  test('the server goes away again halfway: all that waits stays', () async {
    final c = await start();
    final log = c.read(watchLogProvider.notifier);
    await log.keep(movie.id, WatchChange(at: at, position: 1));
    app.watch.failure = down;
    await log.sync();
    expect(waiting(c), hasLength(1));
  });

  test('nothing here and nothing waiting: the server is not asked', () async {
    final c = await start();
    await c.read(watchLogProvider.notifier).sync();
    expect(app.watch.asked, isEmpty);
  });

  test('what the server knows of a download is kept with it', () async {
    await keepMovie();
    app.watch.has[movie.id] = const UserItemDataDto(
      playbackPositionTicks: 30 * minute,
    );
    final c = await start();
    await c.read(watchLogProvider.notifier).sync();
    final log = (await start(away: true)).read(watchLogProvider).value!;
    expect(log.stateOf(movie).playbackPositionTicks, 30 * minute);
  });

  test('marked watched: here while away, on the server else', () async {
    await keepMovie();
    final c = await start(away: true);
    final log = c.read(watchLogProvider.notifier);
    await log.mark(movie, played: true);
    expect(waiting(c)[movie.id]!.played, isTrue);
    expect(app.playback.played, isEmpty);

    // Not on this device: said, not kept.
    app.playback.failures['setPlayed'] = down;
    await expectLater(
      log.mark(TestItems.hevcMovie, played: true),
      throwsA(isA<ServerUnreachable>()),
    );

    app.serverUp = true;
    app.playback.failures.clear();
    await c.read(connectionProvider.notifier).retryNow();
    await log.mark(movie, played: false);
    expect(app.playback.played, {movie.id: false});
    expect(waiting(c), isEmpty, reason: 'the older mark is moot');
  });

  test('another user does not get it, the same one does', () async {
    final change = WatchChange(at: at, position: 1);
    final c = await start(away: true);
    await c.read(watchLogProvider.notifier).keep(movie.id, change);

    app.store.values[SessionStore.sessionKey] = jsonEncode(
      testSession.copyWith(userId: 'someone-else').toJson(),
    );
    expect(waiting(await start()), isEmpty);
    app.signIn();
    expect(waiting(await start()), {movie.id: change});
  });

  test('a damaged file is no reason not to start', () async {
    final c = await start(away: true);
    await c
        .read(watchLogProvider.notifier)
        .keep(movie.id, WatchChange(at: at, position: 1));
    final key = app.appFiles.values.keys.firstWhere(
      (k) => k.startsWith('watch-'),
    );
    app.appFiles.values[key] = '{"changes":';
    expect(waiting(await start()), isEmpty);
  });
}
