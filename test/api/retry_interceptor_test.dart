import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/client_info.dart';
import 'package:lighthouse/api/jellyfin_api.dart';
import 'package:lighthouse/api/models/playback_info_dto.dart';
import 'package:lighthouse/api/models/playback_report.dart';
import 'package:lighthouse/api/playback.dart';
import 'package:lighthouse/api/system.dart';
import 'package:lighthouse/core/failure.dart';
import 'package:lighthouse/features/player/data/device_profile.dart';

import '../support/fake_http.dart';

const client = ClientInfo(deviceId: 'dev-1', device: 'pc');
const url = 'http://jellyfin.test:8096';

const progress = PlaybackProgressInfo(
  itemId: 'm',
  mediaSourceId: 'm',
  positionTicks: 0,
  playMethod: PlayMethod.directPlay,
);

const info = {
  'Id': 'server-1',
  'ServerName': 'Home',
  'Version': '10.11.0',
  'StartupWizardCompleted': true,
};

JellyfinApi api(FakeAdapter adapter, {bool retry = true}) => JellyfinApi(
  baseUrl: url,
  client: client,
  adapter: adapter,
  retry: retry,
  retryDelays: const [Duration.zero, Duration.zero],
);

DioException refused(RequestOptions o) => DioException.connectionError(
  requestOptions: o,
  reason: 'refused',
  error: const SocketException('Connection refused'),
);

/// Fails the first [failures] requests with [error], then answers [body].
FakeAdapter failing(
  int failures,
  DioException Function(RequestOptions) error, {
  Object body = info,
}) {
  var left = failures;
  return FakeAdapter((o) async {
    if (left-- > 0) throw error(o);
    return json(body);
  });
}

void main() {
  test('a GET that found nothing once goes through on the next try', () async {
    final adapter = failing(1, refused);
    final found = await api(adapter).publicSystemInfo();
    expect(found.serverName, 'Home');
    expect(adapter.requests, hasLength(2));
  });

  test('a dropped connection (a stale pooled socket) is tried again', () async {
    final adapter = failing(
      2,
      (o) => DioException(
        requestOptions: o,
        error: const HttpException(
          'Connection closed before full header was received',
        ),
      ),
    );
    await api(adapter).publicSystemInfo();
    expect(adapter.requests, hasLength(3));
  });

  test('two extra tries at most, then the server cannot be reached', () async {
    final adapter = failing(5, refused);
    await expectLater(
      api(adapter).publicSystemInfo(),
      throwsA(isA<ServerUnreachable>()),
    );
    expect(adapter.requests, hasLength(3));
  });

  test('a connect timeout: one extra try', () async {
    final adapter = failing(
      5,
      (o) => DioException.connectionTimeout(
        timeout: const Duration(seconds: 10),
        requestOptions: o,
      ),
    );
    await expectLater(
      api(adapter).publicSystemInfo(),
      throwsA(isA<ServerUnreachable>()),
    );
    expect(adapter.requests, hasLength(2));
  });

  group('not tried again', () {
    final cases = <String, DioException Function(RequestOptions)>{
      'a slow answer': (o) => DioException.receiveTimeout(
        timeout: const Duration(seconds: 30),
        requestOptions: o,
      ),
      'an HTTP error': (o) => DioException.badResponse(
        statusCode: 500,
        requestOptions: o,
        response: Response(requestOptions: o, statusCode: 500),
      ),
      'a bad certificate': (o) =>
          DioException.badCertificate(requestOptions: o),
      'a cancel': (o) =>
          DioException.requestCancelled(requestOptions: o, reason: null),
    };
    for (final MapEntry(key: name, value: error) in cases.entries) {
      test(name, () async {
        final adapter = failing(5, error);
        await expectLater(
          api(adapter).publicSystemInfo(),
          throwsA(isA<Failure>()),
        );
        expect(adapter.requests, hasLength(1));
      });
    }
  });

  test('a POST is sent once: it may have reached the server', () async {
    final adapter = failing(5, refused);
    await expectLater(
      api(adapter).reportPlaybackStart(progress),
      throwsA(isA<ServerUnreachable>()),
    );
    expect(adapter.requests, hasLength(1));
  });

  test('POSTs that are safe twice are tried again', () async {
    var adapter = failing(1, refused, body: {});
    await api(adapter).reportPlaybackProgress(progress);
    expect(adapter.requests, hasLength(2));

    adapter = failing(1, refused, body: {'MediaSources': <Object>[]});
    await api(adapter).playbackInfo(
      'm',
      PlaybackInfoDto(userId: 'u', deviceProfile: appDeviceProfile()),
    );
    expect(adapter.requests, hasLength(2));
  });

  test('every try carries the auth header', () async {
    final adapter = failing(1, refused);
    await api(adapter).publicSystemInfo();
    for (final sent in adapter.requests) {
      expect(sent.headers['Authorization'], client.authorizationHeader());
    }
  });

  test('a probe is not tried again (retry off)', () async {
    final adapter = failing(5, refused);
    await expectLater(
      api(adapter, retry: false).publicSystemInfo(),
      throwsA(isA<ServerUnreachable>()),
    );
    expect(adapter.requests, hasLength(1));
  });
}
