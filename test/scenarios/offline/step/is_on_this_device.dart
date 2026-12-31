import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Given {'Test Movie'} is on this device
///
/// Whole, from an earlier run, with what it belongs to.
Future<void> isOnThisDevice(WidgetTester tester, String name) async {
  final item = itemNamed(name);
  final json = jsonDecode(jsonEncode(item.toJson())) as Map<String, dynamic>;
  app.downloadSource
    ..items[item.id] = json
    ..sizes[item.id] = 1000;
  final described = await app.downloadSource.describe(item.id);
  final parents = [
    for (final id in [item.seriesId, item.seasonId])
      if (id != null) app.library.find(id)!.toJson(),
  ];
  await app.downloads.save(
    described.copyWith(
      stage: .done,
      prepared: true,
      received: 1000,
      parents: [
        for (final p in parents)
          jsonDecode(jsonEncode(p)) as Map<String, dynamic>,
      ],
    ),
  );
  app.downloads.files['${item.id}/${described.fileName}'] = 1000;
}
