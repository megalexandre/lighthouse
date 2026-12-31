import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/models/base_item_dto.dart';
import 'package:lighthouse/api/models/media_source_info.dart';

import '../../../support/fake_downloads.dart';
import '../../../support/fakes.dart';

/// What the steps of a scenario share: the app with its fake server, its
/// download engine and what is kept on the device (see
/// test/support/fake_downloads.dart). Made by `the app is signed in`, each
/// scenario its own.
late TestApp app;

/// The scenario's tester, for the hooks: `Hooks.afterEach` closes the app
/// with it, and gets no tester of its own.
late WidgetTester tester;

/// The item of the fake library with that name (a movie, an episode...).
BaseItemDto movieNamed(String name) => app.library.named(name);

int bytes(num gigabytes) => (gigabytes * 1e9).round();

/// Keeps [name] on the device, as an earlier run left it: whole, or on its
/// way with nothing come yet.
Future<void> keep(String name, {required bool done}) async {
  final id = movieNamed(name).id;
  final download = await app.downloadSource.describe(id);
  final size = download.size!;
  await app.downloads.save(
    download.copyWith(
      stage: done ? .done : .queued,
      prepared: true,
      received: done ? size : 0,
    ),
  );
  if (done) app.downloads.files['$id/${download.fileName}'] = size;
}

/// The library item [name] as the server gives it to who may download it.
void letDownload(String name, int size) {
  final id = movieNamed(name).id;
  app.library.movies = [
    for (final m in app.library.movies)
      m.id == id
          ? m.copyWith(
              canDownload: true,
              mediaSources: [MediaSourceInfo(id: id, size: size)],
            )
          : m,
  ];
  app.downloadSource
    ..sizes[id] = size
    ..items[id] = FakeDownloadSource.itemJson(id, name: name);
}

/// [item], of a series, an album or a folder of books, as the server lists
/// it to who may download it.
void letDownloadPart(BaseItemDto item, int size) {
  app.downloadSource
    ..sizes[item.id] = size
    ..items[item.id] = {
      ...FakeDownloadSource.itemJson(
        item.id,
        name: item.name,
        type: item.type.jsonValue,
      ),
      'SeriesId': ?item.seriesId,
      'SeriesName': ?item.seriesName,
      'SeasonId': ?item.seasonId,
      'IndexNumber': ?item.indexNumber,
      'ParentIndexNumber': ?item.parentIndexNumber,
      'AlbumId': ?item.albumId,
      'Album': ?item.album,
      'UserData': {'Played': item.userData?.played ?? false},
    };
}
