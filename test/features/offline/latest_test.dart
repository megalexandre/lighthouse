import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/models/base_item_dto.dart';
import 'package:lighthouse/features/library/application/library_providers.dart';
import 'package:lighthouse/features/library/data/library_repository.dart';
import 'package:lighthouse/features/offline/application/offline_providers.dart';
import 'package:lighthouse/features/offline/data/offline_library.dart';

import '../../support/fakes.dart';

/// Notes the libraries it is asked about.
class _Asked extends FakeLibraryRepository {
  final askedFor = <String>[];

  @override
  Future<List<BaseItemDto>> latest(String viewId) async {
    askedFor.add(viewId);
    return const [TestItems.testMovie];
  }
}

void main() {
  Future<List<String>> askedFor(String viewId, {required bool offline}) async {
    final library = _Asked();
    final c = ProviderContainer(
      overrides: [
        libraryRepositoryProvider.overrideWithValue(library),
        offlineProvider.overrideWithValue(offline),
      ],
    );
    addTearDown(c.dispose);
    c.listen(latestProvider(viewId), (_, _) {});
    await c.read(latestProvider(viewId).future);
    return library.askedFor;
  }

  final downloads = OfflineView.movies.id;

  test('the server is never asked for the downloads’ libraries', () async {
    expect(await askedFor(downloads, offline: false), isEmpty);
    expect(await askedFor(downloads, offline: true), [downloads]);
    expect(await askedFor('abc', offline: false), ['abc']);
  });
}
