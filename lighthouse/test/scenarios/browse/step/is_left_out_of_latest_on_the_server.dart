import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Given {'Shows'} is left out of Latest on the server
///
/// As jellyfin-web's Settings → Home keeps it, in the user's settings.
Future<void> isLeftOutOfLatestOnTheServer(
  WidgetTester tester,
  String library,
) async {
  final id = itemNamed(library).id;
  app.settings.config = app.settings.config.copyWith(
    latestItemsExcludes: [...app.settings.config.latestItemsExcludes, id],
  );
}
