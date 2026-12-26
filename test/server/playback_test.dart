// The real playback repository against the test server: what it plans for
// the fixtures, that the stream URL serves the file, and that reports move
// the user's watch state.
@Tags(['server'])
library;

import 'dart:convert';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jellyfin_test_server/jellyfin_test_server.dart';
import 'package:lighthouse/api/client_info.dart';
import 'package:lighthouse/api/models/base_item_dto.dart';
import 'package:lighthouse/api/models/media_stream.dart';
import 'package:lighthouse/api/models/playback_report.dart';
import 'package:lighthouse/api/playback.dart';
import 'package:lighthouse/core/ticks.dart';
import 'package:lighthouse/features/auth/data/auth_repository.dart';
import 'package:lighthouse/features/library/data/library_repository.dart';
import 'package:lighthouse/features/player/application/playback_reporter.dart';
import 'package:lighthouse/features/player/data/playback_plan.dart';
import 'package:lighthouse/features/player/data/playback_repository.dart';
import 'package:lighthouse/features/server/data/server_repository.dart';
import 'package:lighthouse/features/streaming/data/network_probe.dart';

void main() {
  late TestServer server;
  late TestUser user;
  late JellyfinLibraryRepository library;
  late JellyfinPlaybackRepository playback;

  late JellyfinNetworkProbe probe;

  /// The same, as the web build plays (a browser's <video> and hls.js).
  late JellyfinPlaybackRepository browser;
  const client = ClientInfo(
    deviceId: 'flutter-playback-tests',
    device: 'tests',
  );
  final dio = Dio(BaseOptions(validateStatus: (_) => true));

  setUpAll(() async => server = await TestServer.start());
  setUp(() async {
    user = await server.createUser();
    final info = await JellyfinServerRepository(() async => client)
        .probe(server.url);
    final session = await JellyfinAuthRepository(() async => client)
        .login(info, user.name, user.password);
    library = JellyfinLibraryRepository(
      session,
      () async => client,
      onUnauthorized: () {},
    );
    playback = JellyfinPlaybackRepository(
      session,
      () async => client,
      onUnauthorized: () {},
    );
    probe = JellyfinNetworkProbe(
      session,
      () async => client,
      onUnauthorized: () {},
    );
    browser = JellyfinPlaybackRepository(
      session,
      () async => client,
      onUnauthorized: () {},
      browser: true,
    );
  });

  Future<BaseItemDto> movie(String name) async {
    final views = await library.views();
    final movies = views.firstWhere((v) => v.collectionType == 'movies');
    final items = await library.children(movies, startIndex: 0, limit: 10);
    return library.item(items.items.firstWhere((m) => m.name == name).id);
  }

  /// The first KB of [plan]'s stream. (12.4 serves static streams without
  /// a token too; the app sends its header anyway.)
  Future<Response<List<int>>> fetch(PlaybackPlan plan) => dio.getUri<List<int>>(
    plan.url,
    options: Options(
      responseType: ResponseType.bytes,
      headers: {...plan.headers, 'Range': 'bytes=0-1023'},
    ),
  );

  /// Plays [plan] "for" [position]: start, then stop there.
  Future<void> playUntil(PlaybackPlan plan, Duration position) async {
    final reporter = PlaybackReporter(
      playback,
      plan,
      status: () => (
        position: position,
        paused: false,
        audioStreamIndex: plan.audioStreamIndex,
        subtitleStreamIndex: plan.subtitleStreamIndex,
        volume: 100,
        muted: false,
      ),
    );
    await reporter.start();
    await reporter.progress();
    await reporter.stop();
  }

  test('Test Movie: direct play, both audio tracks, both subtitles', () async {
    final plan = await playback.prepare(await movie(Fixtures.testMovie));
    expect(plan.method, PlayMethod.directPlay);
    expect(plan.playSessionId, isNotEmpty);
    expect(plan.audioStreams.map((s) => s.language), ['eng', 'por']);
    expect(
      plan.subtitleStreams.map((s) => (s.language, s.deliveryMethod)),
      unorderedEquals([
        ('eng', SubtitleDeliveryMethod.embed),
        ('por', SubtitleDeliveryMethod.external),
      ]),
    );
  });

  test('the stream serves the file', () async {
    final plan = await playback.prepare(await movie(Fixtures.testMovie));
    final res = await fetch(plan);
    expect(res.statusCode, anyOf(200, 206));
    expect(res.data, hasLength(1024));
    // An MKV starts with the EBML magic number.
    expect(res.data!.take(4), [0x1A, 0x45, 0xDF, 0xA3]);
  });

  test('the external subtitle can be downloaded', () async {
    final plan = await playback.prepare(await movie(Fixtures.testMovie));
    final external = plan.subtitleStreams.firstWhere((s) => s.isExternal);
    final res = await dio.getUri<List<int>>(
      serverUrl(server.url, external.deliveryUrl!),
      options: Options(responseType: ResponseType.bytes),
    );
    expect(res.statusCode, 200);
    // Decoded right (the fixture has a BOM for that), ready for mpv.
    expect(utf8.decode(res.data!), contains('Português subtitle one'));
  });

  test('HEVC 10-bit is direct play too (mpv decodes it)', () async {
    final plan = await playback.prepare(await movie(Fixtures.hevcMovie));
    expect(plan.method, PlayMethod.directPlay);
  });

  test('stopping half way saves the resume point', () async {
    final item = await movie(Fixtures.testMovie);
    await playUntil(await playback.prepare(item), const Duration(seconds: 4));

    final after = await library.item(item.id);
    expect(ticksToDuration(after.userData!.playbackPositionTicks).inSeconds, 4);
    expect(after.userData!.played, isFalse);
    expect((await library.resume()).map((i) => i.id), [item.id]);
  });

  test('stopping near the end marks it watched', () async {
    final item = await movie(Fixtures.testMovie);
    await playUntil(
      await playback.prepare(item),
      ticksToDuration(item.runTimeTicks!) - const Duration(milliseconds: 200),
    );
    final after = await library.item(item.id);
    expect(after.userData!.played, isTrue);
    expect(await library.resume(), isEmpty);
  });

  test('watched by hand, and back', () async {
    final item = await movie(Fixtures.hevcMovie);
    expect((await playback.setPlayed(item.id, played: true)).played, isTrue);
    expect((await library.item(item.id)).userData!.played, isTrue);
    expect((await playback.setPlayed(item.id, played: false)).played, isFalse);
    expect((await library.item(item.id)).userData!.played, isFalse);
  });

  test('a season watched by hand marks each of its episodes, and back; '
      'its page counts them', () async {
    final views = await library.views();
    final shows = views.firstWhere((v) => v.collectionType == 'tvshows');
    final show = (await library.children(
      shows,
      startIndex: 0,
      limit: 10,
    )).items.firstWhere((s) => s.name == Fixtures.testShow);
    final season = await library.item(
      (await library.seasons(show.id)).single.id,
    );
    expect(season.childCount, Fixtures.episodeCount);

    Future<List<bool>> played() async => [
      for (final e in await library.episodes(show.id, season.id))
        e.userData?.played ?? false,
    ];
    expect((await playback.setPlayed(season.id, played: true)).played, isTrue);
    expect(await played(), everyElement(isTrue));
    expect((await library.item(season.id)).userData!.played, isTrue);
    expect(
      (await playback.setPlayed(season.id, played: false)).played,
      isFalse,
    );
    expect(await played(), everyElement(isFalse));
  });

  test('starting later asks the server from there', () async {
    final plan = await playback.prepare(
      await movie(Fixtures.testMovie),
      start: const Duration(seconds: 3),
    );
    expect(plan.start, const Duration(seconds: 3));
  });

  test('Test Movie: its chapters, its technical tracks, and seek-bar '
      'thumbnails the app can fetch', () async {
    final item = await movie(Fixtures.testMovie);
    expect(item.chapters.map((c) => c.name), Fixtures.testMovieChapters);
    expect(
      item.chapters.map((c) => ticksToDuration(c.startPositionTicks)),
      Fixtures.testMovieChapterStarts,
    );
    final video = item.mediaStreams.firstWhere(
      (s) => s.type == MediaStreamType.video,
    );
    expect((video.width, video.height), (320, 180));
    expect(video.videoRangeType, 'SDR');

    final MapEntry(key: sourceId, value: widths) =
        item.trickplay.entries.single;
    final info = widths['${Fixtures.trickplayWidth}']!;
    expect(
      (info.width, info.height, info.tileWidth, info.tileHeight),
      (
        Fixtures.trickplayWidth,
        Fixtures.trickplayHeight,
        Fixtures.trickplayTileColumns,
        Fixtures.trickplayTileRows,
      ),
    );
    expect(info.thumbnailCount, Fixtures.trickplayCount);
    // The 10th picture (9 s) is the first of the second tile.
    expect(info.at(const Duration(seconds: 9)), (tile: 1, x: 0, y: 0));

    final tile = await playback.trickplayTile(
      item.id,
      mediaSourceId: sourceId,
      width: info.width,
      index: 0,
    );
    final codec = await ui.instantiateImageCodec(tile);
    final frame = (await codec.getNextFrame()).image;
    expect(
      (frame.width, frame.height),
      (info.width * info.tileWidth, info.height * info.tileHeight),
    );
  });

  test('the network to the server can be measured', () async {
    final clock = Stopwatch()..start();
    final measured = await probe.measure();
    expect(measured!.bitsPerSecond, greaterThan(1000000));
    expect(clock.elapsed, lessThan(const Duration(seconds: 4)));
  });

  group('in a browser', () {
    /// [url] as hls.js asks for it: the session's header (a playlist's
    /// own URLs carry the token too).
    Future<Response<List<int>>> get(Uri url, PlaybackPlan plan) =>
        dio.getUri<List<int>>(
          url,
          options: Options(
            responseType: ResponseType.bytes,
            headers: plan.headers,
          ),
        );

    test('an MKV is transcoded to HLS: H.264 and AAC in TS segments, which '
        'hls.js plays', () async {
      final plan = await browser.prepare(await movie(Fixtures.testMovie));
      expect(plan.method, PlayMethod.transcode);
      expect(plan.url.path, endsWith('/master.m3u8'));
      final query = {
        for (final e in plan.url.queryParameters.entries)
          e.key.toLowerCase(): e.value,
      };
      expect(query['videocodec'], 'h264');
      expect(query['audiocodec'], startsWith('aac'));
      expect(query['segmentcontainer'], 'ts');

      // master.m3u8 → the variant's playlist → its first segment.
      final master = utf8.decode((await get(plan.url, plan)).data!);
      final variant = plan.url.resolve(
        master.split('\n').firstWhere((l) => l.contains('.m3u8')).trim(),
      );
      final playlist = utf8.decode((await get(variant, plan)).data!);
      final segment = variant.resolve(
        playlist
            .split('\n')
            .firstWhere((l) => l.isNotEmpty && !l.startsWith('#'))
            .trim(),
      );
      final res = await get(segment, plan);
      expect(res.statusCode, 200);
      // An MPEG-TS packet starts with the sync byte 0x47.
      expect(res.data!.first, 0x47);
    }, timeout: const Timeout(Duration(minutes: 1)));

    test('the subtitle beside the MKV comes as WebVTT, which <track> '
        'reads', () async {
      final plan = await browser.prepare(await movie(Fixtures.testMovie));
      final external = plan.subtitleStreams.firstWhere((s) => s.isExternal);
      expect(external.deliveryMethod, SubtitleDeliveryMethod.external);
      final res = await dio.getUri<List<int>>(
        serverUrl(server.url, external.deliveryUrl!),
        options: Options(responseType: ResponseType.bytes),
      );
      expect(res.statusCode, 200);
      final text = utf8.decode(res.data!);
      expect(text, startsWith('WEBVTT'));
      expect(text, contains('Português subtitle one'));
    });

    test('another audio track: a stream made with it', () async {
      final item = await movie(Fixtures.testMovie);
      final portuguese = (await playback.prepare(item)).audioStreams
          .firstWhere((s) => s.language == 'por')
          .index;
      final plan = await browser.prepare(item, audioStreamIndex: portuguese);
      expect(plan.method, PlayMethod.transcode);
      expect(plan.audioStreamIndex, portuguese);
      final query = {
        for (final e in plan.url.queryParameters.entries)
          e.key.toLowerCase(): e.value,
      };
      expect(query['audiostreamindex'], '$portuguese');
    });

    test('an MP3 plays as it is, the token in its URL (<audio> sends no '
        'header)', () async {
      final music = (await library.views()).firstWhere(
        (v) => v.collectionType == 'music',
      );
      final albums = await library.children(music, startIndex: 0, limit: 10);
      final album = albums.items.firstWhere(
        (a) => a.name == Fixtures.testAlbum,
      );
      final track = (await library.tracks(album.id)).first;
      final plan = await browser.prepare(track);
      expect(plan.method, PlayMethod.directPlay);
      expect(plan.url.queryParameters, contains('api_key'));
      final res = await dio.getUri<List<int>>(
        plan.url,
        options: Options(
          responseType: ResponseType.bytes,
          headers: {'Range': 'bytes=0-1023'},
        ),
      );
      expect(res.statusCode, anyOf(200, 206));
    });
  });
}
