// How much of a stream mpv really loads: media_kit's defaults (a cache on
// disk) once made its limits count for nothing, and a film was downloaded
// whole, however long.
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:jellyfin_test_server/jellyfin_test_server.dart';
import 'package:lighthouse/features/streaming/domain/buffer_plan.dart';

import 'features/step/i_am_signed_in_as_a_new_user.dart';
import 'features/step/i_play_from.dart';
import 'features/step/world.dart' as world;
import 'support/player.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async => world.server = await TestServer.start());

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
}
