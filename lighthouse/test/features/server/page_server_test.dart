import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/server/data/page_server.dart';

/// The address the app starts with when the Jellyfin plugin served it: the
/// meta tag holds the server's base URL path, the page gives the rest.
void main() {
  final page = Uri.parse('http://jellyfin.lan:8096/Lighthouse/#/connect');

  test('a server at its root', () {
    expect(pageServerAddress('/', page), 'http://jellyfin.lan:8096');
  });

  test('a server with a base URL', () {
    expect(
      pageServerAddress('/jellyfin/', page.resolve('/jellyfin/Lighthouse/')),
      'http://jellyfin.lan:8096/jellyfin',
    );
  });

  test('behind a proxy on https, no port', () {
    expect(
      pageServerAddress(
        '/',
        Uri.parse('https://media.example.com/Lighthouse/'),
      ),
      'https://media.example.com',
    );
  });

  test('no tag, or an empty one: no server', () {
    expect(pageServerAddress(null, page), isNull);
    expect(pageServerAddress('  ', page), isNull);
  });

  test('only a web address counts', () {
    expect(pageServerAddress('javascript:alert(1)', page), isNull);
  });
}
