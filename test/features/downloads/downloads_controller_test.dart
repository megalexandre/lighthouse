import 'dart:async';
import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/models/base_item_dto.dart';
import 'package:lighthouse/api/models/media_source_info.dart';
import 'package:lighthouse/api/models/media_stream.dart';
import 'package:lighthouse/core/failure.dart';
import 'package:lighthouse/features/auth/application/auth_controller.dart';
import 'package:lighthouse/features/downloads/application/downloads_controller.dart';
import 'package:lighthouse/features/downloads/application/group_downloads.dart';
import 'package:lighthouse/features/downloads/application/local_media.dart';
import 'package:lighthouse/features/downloads/data/download.dart';
import 'package:lighthouse/features/downloads/data/download_engine.dart';

import '../../support/fake_downloads.dart';
import '../../support/fakes.dart';

void main() {
  late TestApp app;
  late ProviderContainer container;

  const movie = BaseItemDto(
    id: 'movie-1',
    name: 'Movie',
    type: BaseItemKind.movie,
    mediaSources: [MediaSourceInfo(id: 'movie-1', size: 1000)],
  );

  /// The app opened (again): the disk and the system's downloads stay.
  Future<void> open() async {
    container = app.container();
    await container.read(authControllerProvider.future);
    container.listen(downloadsProvider, (_, _) {});
    await container.read(downloadsProvider.future);
    await pumpEventQueue();
  }

  setUp(() async {
    app = TestApp()..signIn();
    app.downloadSource.sizes['movie-1'] = 1000;
    await open();
  });

  DownloadsController controller() =>
      container.read(downloadsProvider.notifier);
  Download? download([String id = 'movie-1']) =>
      container.read(downloadsProvider).requireValue[id];

  Future<void> add([BaseItemDto item = movie]) async {
    await controller().add(item);
    await pumpEventQueue();
  }

  Future<void> say(DownloadEvent event) async {
    app.downloadEngine.say(event);
    await pumpEventQueue();
  }

  test('asked for, on its way, and here', () async {
    await add();
    expect(download()!.activity, Activity.waiting);
    expect(app.downloadEngine.askedToNotify, isTrue);
    await say(const DownloadProgressed('movie-1', 250, 1000));
    expect(download()!.progress, 0.25);
    app.downloadEngine.finish('movie-1', 1000);
    await pumpEventQueue();
    expect(download()!.done, isTrue);
    expect(app.downloads.saved['movie-1']!['stage'], 'done');
  });

  test('a file of the wrong size is no download', () async {
    await add();
    app.downloadEngine.finish('movie-1', 999);
    await pumpEventQueue();
    expect(download()!.problem, DownloadProblem.incomplete);
    expect(app.downloads.files, isEmpty);
    await controller().resume('movie-1');
    expect(download()!.stage, DownloadStage.queued);
    await pumpEventQueue();
    expect(app.downloadEngine.requests, contains('movie-1'));
  });

  test('no room: it says so and starts nothing', () async {
    app.downloads.free = DownloadsController.spareSpace + 999;
    await expectLater(controller().add(movie), throwsA(isA<NotEnoughSpace>()));
    expect(app.downloadEngine.calls, isEmpty);
    expect(download(), isNull);
  });

  test('what others still have to bring counts as taken', () async {
    app.downloads.free = DownloadsController.spareSpace + 1500;
    await add();
    app.downloadSource.sizes['movie-2'] = 1000;
    final second = movie.copyWith(id: 'movie-2');
    await expectLater(controller().add(second), throwsA(isA<NotEnoughSpace>()));
  });

  test('a picture less is no reason not to have the film', () async {
    app.downloadSource.extraFiles = [
      (
        name: 'primary-x.img',
        fetch: () async => throw const ServerError('HTTP 404', statusCode: 404),
        subtitle: null,
      ),
      (
        name: 'subtitle-3.subrip',
        fetch: () async => Uint8List.fromList([1]),
        subtitle: 3,
      ),
    ];
    await add();
    expect(download()!.prepared, isTrue);
    expect(download()!.subtitles, {3: 'subtitle-3.subrip'});
    expect(app.downloadEngine.requests, contains('movie-1'));
  });

  test('paused, removed', () async {
    await add();
    await controller().pause('movie-1');
    expect(download()!.stage, DownloadStage.paused);
    // Said before the engine heard of it.
    await say(const DownloadFinished('movie-1'));
    expect(download()!.stage, DownloadStage.paused);
    await controller().remove('movie-1');
    expect(download(), isNull);
    expect(app.downloads.saved, isEmpty);
    expect(app.downloadEngine.calls.last, 'cancel movie-1');
  });

  test("the notification's buttons", () async {
    await add();
    await say(const DownloadPaused('movie-1'));
    expect(download()!.stage, DownloadStage.paused);
    await say(const DownloadProgressed('movie-1', 10, 1000));
    expect(download()!.stage, DownloadStage.queued);
    await say(const DownloadCancelled('movie-1'));
    expect(download(), isNull);
    expect(app.downloads.saved, isEmpty);
  });

  group('the app opened again', () {
    test(
      'goes on with what the system forgot, not with a paused one',
      () async {
        await add();
        await add(movie.copyWith(id: 'movie-2'));
        await controller().pause('movie-2');
        container.dispose();
        app.downloadEngine.requests.clear();
        app.downloadEngine.calls.clear();
        await open();
        expect(app.downloadEngine.calls, ['download movie-1']);
        expect(download('movie-2')!.stage, DownloadStage.paused);
      },
    );

    test('leaves alone what still goes on', () async {
      await add();
      container.dispose();
      app.downloadEngine.calls.clear();
      await open();
      expect(app.downloadEngine.calls, isEmpty);
    });

    test('finds what came meanwhile, and what is gone', () async {
      await add();
      container.dispose();
      app.downloads.files['movie-1/media.mkv'] = 1000;
      app.downloadEngine.requests.clear();
      await open();
      expect(download()!.done, isTrue);

      container.dispose();
      app.downloads.files.clear();
      await open();
      expect(download()!.problem, DownloadProblem.incomplete);
    });
  });

  test('signed out: nothing goes on, and it is all back later', () async {
    await add();
    await container.read(authControllerProvider.notifier).logout();
    await pumpEventQueue();
    expect(container.read(downloadsProvider).requireValue, isEmpty);
    expect(app.downloadEngine.requests, isEmpty);
    expect(app.downloads.saved, contains('movie-1'));

    app.signIn();
    container.dispose();
    await open();
    expect(app.downloadEngine.requests, contains('movie-1'));
  });

  test('a server that does not answer the engine is asked again', () {
    fakeAsync((time) {
      container = app.container();
      container.listen(downloadsProvider, (_, _) {});
      time.flushMicrotasks();
      time.elapse(const Duration(milliseconds: 1));
      controller().add(movie);
      time.elapse(const Duration(milliseconds: 1));
      app.downloadEngine
        ..calls.clear()
        ..requests.clear()
        ..say(const DownloadInterrupted('movie-1'));
      time.elapse(const Duration(seconds: 29));
      expect(app.downloadEngine.calls, isEmpty);
      time.elapse(const Duration(seconds: 2));
      expect(app.downloadEngine.calls, ['download movie-1']);
      container.dispose();
    });
  });

  group('several at once', () {
    const ids = ['e1', 'e2', 'e3'];
    const series = (
      id: 'series-1',
      name: 'Show',
      type: BaseItemKind.series,
      seriesId: null,
    );

    setUp(() {
      for (final (at, id) in ids.indexed) {
        app.downloadSource
          ..sizes[id] = 1000
          ..items[id] = {
            ...FakeDownloadSource.itemJson(id, name: id, type: 'Episode'),
            'SeriesId': 'series-1',
            'SeriesName': 'Show',
            'IndexNumber': at + 1,
          };
      }
    });

    Future<List<Download>> files() => app.downloadSource.filesIn(series);

    Future<void> addAll() async {
      await controller().addAll(await files());
      await pumpEventQueue();
    }

    test('each is described in its turn, and all come in order', () async {
      await controller().addAll(await files());
      // All of them are wanted at once, before the server is asked more.
      expect(app.downloads.saved.keys, ids);
      await pumpEventQueue();
      expect(app.downloadSource.described, ids);
      expect(app.downloadEngine.calls, [for (final id in ids) 'download $id']);
      expect(download('e2')!.fileName, 'media.mkv');
      expect(download('e2')!.source, isNotNull);
    });

    test('what is here or on its way is not asked for again', () async {
      await controller().add(
        BaseItemDto.fromJson(app.downloadSource.items['e2']!),
      );
      await pumpEventQueue();
      app.downloadEngine.calls.clear();
      await addAll();
      expect(app.downloadEngine.calls, ['download e1', 'download e3']);
    });

    test('they fit together, or none starts', () async {
      app.downloads.free = DownloadsController.spareSpace + 2999;
      await expectLater(addAll(), throwsA(isA<NotEnoughSpace>()));
      expect(app.downloads.saved, isEmpty);
      app.downloads.free = DownloadsController.spareSpace + 3000;
      await addAll();
      expect(app.downloads.saved, hasLength(3));
    });

    test('paused and gone on with, all of them', () async {
      await addAll();
      await controller().pauseAll(ids);
      expect(app.downloadEngine.requests, isEmpty);
      expect(groupStatusOf(ids.map((id) => download(id)!)), (
        here: 0,
        wanted: 3,
        stage: DownloadStage.paused,
        activity: Activity.waiting,
      ));
      app.downloadEngine.calls.clear();
      await controller().resumeAll(ids);
      await pumpEventQueue();
      expect(app.downloadEngine.calls, [for (final id in ids) 'download $id']);
    });

    test('some removed: the others stay', () async {
      await addAll();
      await controller().removeAll(['e1', 'e3']);
      expect(app.downloads.saved.keys, ['e2']);
      expect(app.downloadEngine.requests.keys, ['e2']);
    });

    test('one the server no longer has does not hold the others', () async {
      final wanted = await files();
      app.downloadSource.refused['e1'] = const ServerError(
        'HTTP 404',
        statusCode: 404,
      );
      await controller().addAll(wanted);
      await pumpEventQueue();
      expect(download('e1')!.problem, DownloadProblem.gone);
      expect(app.downloadEngine.requests.keys, ['e2', 'e3']);
    });

    test('the app closed halfway: the rest comes when it opens', () async {
      final wanted = await files();
      app.downloadSource.failure = const ServerUnreachable(testUrl);
      await controller().addAll(wanted);
      await pumpEventQueue();
      expect(app.downloadEngine.calls, isEmpty);
      container.dispose();
      app.downloadSource.failure = null;
      await open();
      expect(app.downloadEngine.calls, [for (final id in ids) 'download $id']);
    });

    test('a server that goes away is asked again, once for all', () {
      fakeAsync((time) {
        container = app.container();
        container.listen(downloadsProvider, (_, _) {});
        time.elapse(const Duration(milliseconds: 1));
        late List<Download> wanted;
        unawaited(files().then((f) => wanted = f));
        time.flushMicrotasks();
        app.downloadSource
          ..failure = const ServerUnreachable(testUrl)
          ..described.clear();
        unawaited(controller().addAll(wanted));
        time.elapse(const Duration(seconds: 29));
        expect(app.downloadSource.asked, 1);
        app.downloadSource.failure = null;
        time.elapse(const Duration(seconds: 2));
        expect(app.downloadEngine.calls, [
          for (final id in ids) 'download $id',
        ]);
        container.dispose();
      });
    });
  });

  group('played from here', () {
    setUp(() async {
      app.downloadSource.extraFiles = [
        (
          name: 'subtitle-3.subrip',
          fetch: () async => Uint8List.fromList([1]),
          subtitle: 3,
        ),
      ];
      await add();
    });
    LocalMedia local() => container.read(localMediaProvider);

    test('only once it is whole', () async {
      expect(await local().plan(movie), isNull);
      app.downloadEngine.finish('movie-1', 1000);
      await pumpEventQueue();
      final plan = (await local().plan(movie))!;
      expect(plan.local, isTrue);
      expect(plan.url, Uri.file('/downloads/movie-1/media.mkv'));
      expect(plan.headers, isEmpty);
      expect((plan.audioStreamIndex, plan.subtitleStreamIndex), (1, null));
    });

    test('its subtitles, in the file and beside it', () async {
      app.downloadEngine.finish('movie-1', 1000);
      await pumpEventQueue();
      final plan = (await local().plan(movie, subtitleStreamIndex: 3))!;
      expect(plan.subtitleStreamIndex, 3);
      final [inFile, beside] = plan.subtitleStreams;
      expect(inFile.deliveryMethod, SubtitleDeliveryMethod.embed);
      expect(
        beside.deliveryUrl,
        '${Uri.file('/downloads/movie-1/subtitle-3.subrip')}',
      );
    });
  });
}
