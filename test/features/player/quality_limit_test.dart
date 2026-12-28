import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/client_info.dart';
import 'package:lighthouse/api/models/playback_report.dart';
import 'package:lighthouse/core/failure.dart';
import 'package:lighthouse/features/player/data/playback_plan.dart';
import 'package:lighthouse/features/player/data/playback_repository.dart';
import 'package:lighthouse/features/streaming/domain/bitrate.dart';
import 'package:lighthouse/features/streaming/domain/quality_policy.dart';

import '../../support/fake_http.dart';
import '../../support/fakes.dart';

/// The quality limit in what the app asks the server for, and what it does
/// when the server cannot convert a file down to it.
void main() {
  const client = ClientInfo(deviceId: 'dev-1', device: 'pc');
  const file = 10000000;
  const low = Bitrate(4000000);

  /// A server with one file of [file] bits per second. Over the limit it
  /// [offers] a converted one, or nothing.
  (JellyfinPlaybackRepository, FakeAdapter) server({
    bool offers = true,
    bool? mayConvert = true,
  }) {
    final http = FakeAdapter((options) async {
      if (options.path == '/Users/Me') {
        if (mayConvert == null) return json({}, status: 500);
        return json({
          'Id': 'u',
          'Name': 'alice',
          'Policy': {'EnableVideoPlaybackTranscoding': mayConvert},
        });
      }
      final body = options.data as Map<String, dynamic>;
      final most = body['MaxStreamingBitrate'] as int?;
      final fits = most == null || most >= file;
      return json({
        'PlaySessionId': 'p',
        'MediaSources': [
          {
            'Id': 's',
            'Bitrate': file,
            'SupportsDirectPlay': fits,
            if (!fits && offers) 'TranscodingUrl': '/videos/x/master.m3u8',
          },
        ],
      });
    });
    return (
      JellyfinPlaybackRepository(
        testSession,
        () async => client,
        onUnauthorized: () {},
        adapter: http,
        browser: false,
      ),
      http,
    );
  }

  Future<PlaybackPlan> play(
    JellyfinPlaybackRepository playback,
    QualityLimit? limit,
  ) => playback.prepare(TestItems.testMovie, limit: limit);

  List<Object?> limitsAsked(FakeAdapter http) => [
    for (final RequestOptions(:path, :data) in http.requests)
      if (path.endsWith('/PlaybackInfo'))
        (data as Map<String, dynamic>)['MaxStreamingBitrate'],
  ];

  test('goes into PlaybackInfo and its device profile', () async {
    final (playback, http) = server();
    final plan = await play(playback, const QualityLimit.chosen(low));
    final body = http.requests.single.data as Map<String, dynamic>;
    expect(body['MaxStreamingBitrate'], 4000000);
    expect(
      (body['DeviceProfile'] as Map<String, dynamic>)['MaxStreamingBitrate'],
      4000000,
    );
    expect(plan.converted, isTrue);
    expect(plan.bitrate, low);
  });

  test('none: the file, asked for once', () async {
    final (playback, http) = server();
    final plan = await play(playback, null);
    expect(plan.method, PlayMethod.directPlay);
    expect(plan.bitrate, const Bitrate(file));
    expect(limitsAsked(http), [null]);
  });

  test('advised, and the file fits: nothing else is asked', () async {
    final (playback, http) = server();
    final plan = await play(
      playback,
      const QualityLimit.advised(Bitrate(20000000)),
    );
    expect(plan.converted, isFalse);
    expect(http.requests, hasLength(1));
  });

  test('advised, and the server converts: the converted one', () async {
    final (playback, http) = server();
    final plan = await play(playback, const QualityLimit.advised(low));
    expect(plan.converted, isTrue);
    expect(limitsAsked(http), [4000000]);
  });

  test('advised, but the user may not convert: the file as it is', () async {
    final (playback, http) = server(mayConvert: false);
    final plan = await play(playback, const QualityLimit.advised(low));
    expect(plan.method, PlayMethod.directPlay);
    expect(plan.bitrate, const Bitrate(file));
    expect(limitsAsked(http), [4000000, null]);
  });

  test('advised, but the server offers nothing: the file as it is', () async {
    final (playback, http) = server(offers: false);
    final plan = await play(playback, const QualityLimit.advised(low));
    expect(plan.method, PlayMethod.directPlay);
    expect(limitsAsked(http), [4000000, null]);
  });

  test('advised, and the server does not say: taken as it may', () async {
    final (playback, _) = server(mayConvert: null);
    final plan = await play(playback, const QualityLimit.advised(low));
    expect(plan.converted, isTrue);
  });

  test('chosen: holds, also when it means not playing', () async {
    final (playback, http) = server(offers: false);
    await expectLater(
      play(playback, const QualityLimit.chosen(low)),
      throwsA(isA<NotPlayable>()),
    );
    expect(limitsAsked(http), [4000000]);
  });
}
