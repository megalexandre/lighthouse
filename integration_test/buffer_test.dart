// What mpv really loads of a stream, and tells of it: media_kit's defaults (a cache on
// disk) once made its limits count for nothing, and a film was downloaded
// whole, however long.
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:jellyfin_test_server/jellyfin_test_server.dart';
import 'package:lighthouse/features/streaming/application/network_meter.dart';
import 'package:lighthouse/features/streaming/application/stream_monitor.dart';
import 'package:lighthouse/features/streaming/domain/adaptation_policy.dart';
import 'package:lighthouse/features/streaming/domain/bitrate.dart';
import 'package:lighthouse/features/streaming/domain/buffer_plan.dart';
import 'package:lighthouse/features/streaming/domain/stream_health.dart';
import 'package:media_kit/media_kit.dart';

import 'features/step/i_am_signed_in_as_a_new_user.dart';
import 'features/step/i_play_from.dart';
import 'features/step/world.dart' as world;
import 'support/app.dart';
import 'support/player.dart';
import 'support/slow_server.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    MediaKit.ensureInitialized();
    world.server = await TestServer.start();
  });

  testWidgets('mpv loads as far ahead as the plan says, in memory', (
    tester,
  ) async {
    await signInAsANewUser(tester);
    await iPlayFrom(tester, Fixtures.testMovie, 'Movies');
    final engine = mpvEngine(tester);

    // The app's plan: more than the 10 s movie has, so all of it.
    expect(await engine.mpvProperty('cache-on-disk'), 'no');
    await loadsAllOf(tester, engine);

    final plan = playerSession(tester).plan;
    await engine.open(
      plan.url,
      headers: plan.headers,
      buffer: const BufferPlan(
        ahead: Duration(seconds: 2),
        budget: BufferBudget.desktop,
      ),
    );
    await engine.pause();
    await loadsNoMoreThan(tester, engine, const Duration(seconds: 6));
  });

  testWidgets("the network's speed, from how a stream loads", (tester) async {
    await signInAsANewUser(tester);
    await iPlayFrom(tester, Fixtures.testMovie, 'Movies');
    final session = playerSession(tester);
    final movie = await Dio().getUri<List<int>>(
      session.plan.url,
      options: Options(
        headers: session.plan.headers,
        responseType: ResponseType.bytes,
      ),
    );
    // The movie takes 200 kbps: about 6 s to load it at this speed.
    const speed = 320000;
    final slow = await SlowServer.start(movie.data!, bitsPerSecond: speed);
    addTearDown(slow.stop);

    const plan = BufferPlan(
      ahead: Duration(minutes: 2),
      budget: BufferBudget.desktop,
    );
    final meter = NetworkMeter(plan);
    final samples = session.engine.networkSamples.listen(meter.add);
    addTearDown(samples.cancel);
    unawaited(session.engine.open(slow.url, buffer: plan));
    await waitUntil(
      tester,
      () => meter.measured != null,
      reason: 'the meter to see enough of it',
    );
    expect(
      meter.measured!.bitsPerSecond,
      inInclusiveRange(speed * 0.6, speed * 1.4),
    );
  });

  testWidgets('a stream too much for the network is seen as such', (
    tester,
  ) async {
    await signInAsANewUser(tester);
    await iPlayFrom(tester, Fixtures.testMovie, 'Movies');
    final session = playerSession(tester);
    final movie = await Dio().getUri<List<int>>(
      session.plan.url,
      options: Options(
        headers: session.plan.headers,
        responseType: ResponseType.bytes,
      ),
    );
    // Half of what the movie takes: it stops for data again and again.
    final slow = await SlowServer.start(movie.data!, bitsPerSecond: 100000);
    addTearDown(slow.stop);

    final engine = session.engine;
    var loadedTo = Duration.zero;
    final buffer = engine.bufferStream.listen((to) => loadedTo = to);
    addTearDown(buffer.cancel);
    unawaited(
      engine.open(
        slow.url,
        buffer: const BufferPlan(
          ahead: Duration(minutes: 2),
          budget: BufferBudget.desktop,
        ),
      ),
    );
    final monitor = StreamMonitor();
    StreamHealth? health;
    final looks = Timer.periodic(const Duration(seconds: 1), (_) {
      health ??= monitor.add(
        StreamLook(
          position: engine.position,
          loadedTo: loadedTo,
          duration: engine.duration,
          playing: engine.playing,
        ),
      );
    });
    addTearDown(looks.cancel);
    await waitUntil(
      tester,
      () => health != null,
      reason: 'the monitor to have watched enough of it',
      timeout: const Duration(seconds: 30),
    );
    expect(health!.loading, inInclusiveRange(0.3, 0.8));
    expect(
      const AdaptationPolicy().carried(
        health!,
        stream: Bitrate(session.plan.source.bitrate!),
      ),
      isNotNull,
    );
  });
}
