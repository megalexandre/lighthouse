import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/client_info.dart';
import 'package:lighthouse/api/system.dart';
import 'package:lighthouse/features/server/data/server_repository.dart';

import '../../support/fake_http.dart';

const client = ClientInfo(deviceId: 'dev-1', device: 'pc');

/// Public info, as the server answers it after [redirects].
ResponseBody info({List<RedirectRecord> redirects = const []}) => json({
  'Id': 'srv',
  'ServerName': 'Home',
  'Version': '10.11.0',
  'StartupWizardCompleted': true,
})..redirects = redirects;

RedirectRecord to(String location) =>
    RedirectRecord(302, 'GET', Uri.parse(location));

void main() {
  group('serverBaseUrl', () {
    test('drops the endpoint, keeping a sub-path', () {
      expect(
        serverBaseUrl(Uri.parse('https://example.com/System/Info/Public')),
        'https://example.com',
      );
      expect(
        serverBaseUrl(
          Uri.parse('https://example.com:8920/jellyfin/System/Info/Public'),
        ),
        'https://example.com:8920/jellyfin',
      );
    });

    test('null for a page that is not the endpoint', () {
      expect(serverBaseUrl(Uri.parse('https://sso.example.com/login')), isNull);
    });
  });

  group('probe', () {
    Future<String> probedUrl(String typed, ResponseBody answer) async {
      final servers = JellyfinServerRepository(
        () async => client,
        adapter: FakeAdapter((_) async => answer),
      );
      return (await servers.probe(typed)).url;
    }

    test('keeps the address the server redirects to', () async {
      // A proxy sends http to https: the login, a POST, is not redirected.
      expect(
        await probedUrl(
          'http://jellyfin.example.com',
          info(
            redirects: [to('https://jellyfin.example.com/System/Info/Public')],
          ),
        ),
        'https://jellyfin.example.com',
      );
    });

    test('keeps the typed address when there is no redirect', () async {
      expect(
        await probedUrl('http://jellyfin.example.com', info()),
        'http://jellyfin.example.com',
      );
    });

    test(
      'keeps the typed address when the redirect is not the server',
      () async {
        expect(
          await probedUrl(
            'http://jellyfin.example.com',
            info(redirects: [to('https://jellyfin.example.com/login')]),
          ),
          'http://jellyfin.example.com',
        );
      },
    );
  });
}
