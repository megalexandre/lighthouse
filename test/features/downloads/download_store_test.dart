import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/downloads/data/download.dart';
import 'package:lighthouse/features/downloads/data/download_store.dart';

import '../../support/fake_downloads.dart';

void main() {
  late Directory root;
  late FileDownloadStore store;

  FileDownloadStore of(String user) =>
      FileDownloadStore(() async => root, serverId: 'server-id', userId: user);

  setUp(() async {
    root = await Directory.systemTemp.createTemp('download-store-');
    addTearDown(() => root.delete(recursive: true));
    store = of('alice');
  });

  Download download(String id) => Download(
    itemJson: FakeDownloadSource.itemJson(id),
    parents: [FakeDownloadSource.itemJson('series', type: 'Series')],
    sourceJson: {'Id': id, 'MediaStreams': <Object>[]},
    subtitles: const {3: 'subtitle-3.subrip'},
    fileName: 'media.mkv',
    size: 42,
    stage: DownloadStage.failed,
    problem: DownloadProblem.noSpace,
    prepared: true,
    added: DateTime(2026, 12, 31),
  );

  test('what is saved comes back, to its own user only', () async {
    await store.save(download('movie-1'));
    final back = (await of('alice').load()).single;
    expect(back.toJson(), download('movie-1').toJson());
    expect(await of('bob').load(), isEmpty);
  });

  test('an id from the server never leaves the downloads folder', () async {
    const evil = '../../../evil';
    await store.save(download(evil));
    await store.writeExtra(evil, 'subtitle-3.srt', Uint8List(1));
    for (final file in root.listSync(recursive: true)) {
      expect(file.path, isNot(contains('evil')));
    }
    expect((await store.load()).single.id, evil);
    await expectLater(store.locate('a', '../b'), throwsArgumentError);
  });

  test('a damaged one is left out, and the others stay', () async {
    await store.save(download('movie-1'));
    await store.save(download('movie-2'));
    final about = await store.locate('movie-1', 'item.json');
    File.fromUri(about).writeAsStringSync('{"item":');
    expect((await store.load()).map((d) => d.id), ['movie-2']);
  });

  test('removed, all its files go', () async {
    await store.save(download('movie-1'));
    final file = File.fromUri(await store.locate('movie-1', 'media.mkv'))
      ..writeAsBytesSync([1, 2, 3]);
    expect(await store.sizeOf('movie-1', 'media.mkv'), 3);
    await store.remove('movie-1');
    expect(file.parent.existsSync(), isFalse);
    expect(await store.load(), isEmpty);
    expect(await store.sizeOf('movie-1', 'media.mkv'), isNull);
  });

  test('the free space is asked of the system', () async {
    expect(await store.freeSpace(), greaterThan(0));
  });

  test('no token is kept with the tracks', () {
    final kept = withoutTokens({
      'Id': 'a',
      'TranscodingUrl': '/videos/a?ApiKey=secret',
      'MediaStreams': [
        {'Index': 0, 'DeliveryUrl': '/Videos/a?ApiKey=secret', 'Codec': 'srt'},
      ],
    });
    expect('$kept', isNot(contains('secret')));
    expect((kept['MediaStreams']! as List).single, {
      'Index': 0,
      'Codec': 'srt',
    });
  });

  test("a file's ending is letters and digits only", () {
    expect(fileEnding(path: r'D:\Films\A.Film.MKV'), 'mkv');
    expect(fileEnding(path: '/a/b.c/d', container: 'mov,mp4'), 'mov');
    expect(fileEnding(path: '/a/x.m/../k'), 'bin');
    expect(fileEnding(), 'bin');
  });
}
