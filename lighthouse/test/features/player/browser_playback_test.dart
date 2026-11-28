import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/client_info.dart';
import 'package:lighthouse/api/models/playback_report.dart';
import 'package:lighthouse/features/player/data/device_profile.dart';
import 'package:lighthouse/features/player/data/playback_repository.dart';
import 'package:lighthouse/features/player/data/tracks.dart';

import '../../support/fake_http.dart';
import '../../support/fakes.dart';

/// Playing in a browser (the web build): what its `<video>` can and cannot
/// do changes what the app asks the server for.
void main() {
  const client = ClientInfo(deviceId: 'dev-1', device: 'Firefox');

  /// The Test Movie as the 12.4 server answers: an MKV (direct play for
  /// mpv), audio 2 (eng, the file's default) and 3 (por), subtitle 0 a
  /// file beside it, 4 inside the MKV.
  final captured = jsonDecode(
    File('test/fixtures/api/playback_info.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  Map<String, dynamic> withDefaults({int? audio, int? subtitle}) {
    final copy = jsonDecode(jsonEncode(captured)) as Map<String, dynamic>;
    final source = (copy['MediaSources'] as List).first as Map<String, dynamic>;
    if (audio != null) source['DefaultAudioStreamIndex'] = audio;
    if (subtitle != null) source['DefaultSubtitleStreamIndex'] = subtitle;
    return copy;
  }

  const transcoded = {
    'PlaySessionId': 'p2',
    'MediaSources': [
      {
        'Id': 'src',
        'SupportsTranscoding': true,
        'TranscodingUrl': '/videos/x/master.m3u8?ApiKey=token-1',
      },
    ],
  };

  /// Answers the first PlaybackInfo with [first], any later one with
  /// [transcoded].
  (JellyfinPlaybackRepository, FakeAdapter) repository(
    Map<String, dynamic> first, {
    bool browser = true,
  }) {
    final http = FakeAdapter(
      (options) async => json(
        (options.data as Map<String, dynamic>)['EnableDirectPlay'] == false
            ? transcoded
            : first,
      ),
    );
    return (
      JellyfinPlaybackRepository(
        testSession,
        () async => client,
        onUnauthorized: () {},
        adapter: http,
        browser: browser,
      ),
      http,
    );
  }

  Map<String, dynamic> body(FakeAdapter http, int request) =>
      http.requests[request].data as Map<String, dynamic>;

  test(
    'the file plays as it is: the token in its URL, no file tracks',
    () async {
      final (playback, http) = repository(captured);
      final plan = await playback.prepare(TestItems.testMovie);
      expect(http.requests, hasLength(1));
      expect(
        (body(http, 0)['DeviceProfile'] as Map<String, dynamic>)['Name'],
        'Lighthouse (web)',
      );
      expect(plan.method, PlayMethod.directPlay);
      // <video src> sends no headers.
      expect(plan.url.queryParameters['api_key'], 'token-1');
      expect(plan.embeddedTracks, isFalse);
      // Another audio track: a new stream, not mpv's track switch.
      expect(audioAction(plan, 3), const RestartStream());
      expect(subtitleAction(plan, 4, baseUrl: testUrl), const RestartStream());
      // A subtitle file beside the video still loads as it is.
      expect(subtitleAction(plan, 0, baseUrl: testUrl), isA<AddSubtitle>());
    },
  );

  test('the desktop keeps the token out of the URL', () async {
    final (playback, _) = repository(captured, browser: false);
    final plan = await playback.prepare(TestItems.testMovie);
    expect(plan.url.queryParameters, isNot(contains('api_key')));
    expect(plan.embeddedTracks, isTrue);
    expect(audioAction(plan, 3), const SelectTrack('2'));
  });

  test(
    'an audio track the browser would not play: transcoded with it',
    () async {
      // The user's language picks Portuguese, the file's default is English.
      final (playback, http) = repository(withDefaults(audio: 3));
      final plan = await playback.prepare(TestItems.testMovie);
      expect(http.requests, hasLength(2));
      final again = body(http, 1);
      expect(again['AudioStreamIndex'], 3);
      expect(again['EnableDirectPlay'], isFalse);
      expect(again['EnableDirectStream'], isFalse);
      expect(plan.method, PlayMethod.transcode);
      expect(plan.audioStreamIndex, 3);
    },
  );

  test('asked for the audio the file plays anyway: still the file', () async {
    final (playback, http) = repository(captured);
    final plan = await playback.prepare(
      TestItems.testMovie,
      audioStreamIndex: 2,
    );
    expect(http.requests, hasLength(1));
    expect(plan.method, PlayMethod.directPlay);
  });

  test('a subtitle inside the file: burned into a transcode', () async {
    final (playback, http) = repository(withDefaults(subtitle: 4));
    final plan = await playback.prepare(TestItems.testMovie);
    expect(body(http, 1)['SubtitleStreamIndex'], 4);
    expect(plan.method, PlayMethod.transcode);
  });

  test('the browser profile: direct play only of what <video> plays', () {
    final json = browserDeviceProfile().toJson();
    final direct = (json['DirectPlayProfiles'] as List)
        .cast<Map<String, dynamic>>();
    // Every profile names its containers: none is "anything".
    expect(direct.every((p) => p['Container'] != null), isTrue);
    expect(direct.map((p) => p['Container']), isNot(contains(contains('mkv'))));
    final video = (json['TranscodingProfiles'] as List)
        .cast<Map<String, dynamic>>()
        .firstWhere((p) => p['Type'] == 'Video');
    expect(video, containsPair('Protocol', 'hls'));
    expect(video, containsPair('VideoCodec', 'h264'));
    final subtitles = (json['SubtitleProfiles'] as List)
        .cast<Map<String, dynamic>>();
    expect(
      subtitles,
      contains(equals({'Format': 'vtt', 'Method': 'External'})),
    );
    expect(
      subtitles,
      contains(equals({'Format': 'pgssub', 'Method': 'Encode'})),
    );
    expect(subtitles.where((s) => s['Method'] == 'Embed'), isEmpty);
  });
}
