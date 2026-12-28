import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/client_info.dart';
import 'package:lighthouse/api/models/user_configuration.dart';
import 'package:lighthouse/core/storage.dart';
import 'package:lighthouse/features/settings/data/settings_repository.dart';
import 'package:lighthouse/features/streaming/domain/bitrate.dart';
import 'package:lighthouse/features/streaming/domain/quality_choice.dart';

import '../../support/fake_http.dart';
import '../../support/fakes.dart';

void main() {
  const client = ClientInfo(deviceId: 'dev-1', device: 'pc');

  /// What GET /Users/Me returns: fields the app models and some it does not.
  final serverConfig = {
    'AudioLanguagePreference': 'eng',
    'SubtitleMode': 'Default',
    'EnableNextEpisodeAutoPlay': true,
    'OrderedViews': ['a', 'b'],
    'HidePlayedInLatest': true,
    'CastReceiverId': 'chromecast',
  };

  late FakeAdapter adapter;
  late MemoryKeyValueStore store;
  late JellyfinSettingsRepository repo;

  setUp(() {
    adapter = FakeAdapter((options) async {
      if (options.uri.path == '/Users/Me') {
        return json({
          'Id': 'user-id',
          'Name': 'alice',
          'Configuration': serverConfig,
        });
      }
      return json('', status: 204);
    });
    store = MemoryKeyValueStore();
    repo = JellyfinSettingsRepository(
      testSession,
      () async => client,
      store,
      onUnauthorized: () {},
      adapter: adapter,
    );
  });

  test('reads the user configuration', () async {
    final config = await repo.userConfiguration();
    expect(config.audioLanguagePreference, 'eng');
    expect(config.subtitleMode, SubtitlePlaybackMode.defaultMode);
  });

  test('an update sends every field back, the changed ones changed', () async {
    final saved = await repo.updateUserConfiguration(
      audioLanguage: 'por',
      subtitleMode: SubtitlePlaybackMode.onlyForced,
    );
    final post = adapter.requests.last;
    expect(post.method, 'POST');
    expect(post.uri.path, '/Users/Configuration');
    expect(post.uri.queryParameters, {'userId': testSession.userId});
    expect(post.data, {
      ...serverConfig,
      'AudioLanguagePreference': 'por',
      'PlayDefaultAudioTrack': false,
      'SubtitleMode': 'OnlyForced',
    });
    expect(saved.audioLanguagePreference, 'por');
  });

  test(
    '"no preference" is an empty language, and plays the default track',
    () async {
      await repo.updateUserConfiguration(audioLanguage: noLanguage);
      expect(
        (adapter.requests.last.data as Map)['AudioLanguagePreference'],
        '',
      );
    },
  );

  test('every subtitle mode has the server name', () {
    final names = {
      for (final m in SubtitlePlaybackMode.values)
        UserConfiguration(subtitleMode: m).toJson()['SubtitleMode'],
    };
    expect(names, {'Default', 'Always', 'OnlyForced', 'None', 'Smart'});
  });

  test('the quality stays on this device', () async {
    expect(await repo.quality(), const AutomaticQuality());
    const limit = LimitedQuality(Bitrate(4000000));
    await repo.setQuality(limit);
    expect(await repo.quality(), limit);
    expect(adapter.requests, isEmpty);
    expect(jsonDecode(store.values['playback_settings']!), {
      'maxStreamingBitrate': 4000000,
    });
    await repo.setQuality(const MaximumQuality());
    expect(await repo.quality(), const MaximumQuality());
    await repo.setQuality(const AutomaticQuality());
    expect(await repo.quality(), const AutomaticQuality());
  });

  test('a quality chosen before there was Automatic holds', () async {
    store.values['playback_settings'] = '{"maxStreamingBitrate": null}';
    expect(await repo.quality(), const MaximumQuality());
    store.values['playback_settings'] = '{"maxStreamingBitrate": 8000000}';
    expect(await repo.quality(), const LimitedQuality(Bitrate(8000000)));
    // Other settings saved, this one never touched.
    store.values['playback_settings'] = '{"swipeSeek": false}';
    expect(await repo.quality(), const AutomaticQuality());
  });

  group('a stored value of another shape', () {
    // Valid JSON, but not what this app writes (another version of it,
    // a damaged keyring entry): automatic, and saving writes it anew.
    for (final stored in [
      '[]',
      '"8000000"',
      'null',
      '{"maxStreamingBitrate": "8000000"}',
      '{"maxStreamingBitrate": 8.5}',
      '{"maxStreamingBitrate": 0}',
      'not json',
    ]) {
      test(stored, () async {
        store.values['playback_settings'] = stored;
        expect(await repo.quality(), const AutomaticQuality());

        const limit = LimitedQuality(Bitrate(4000000));
        await repo.setQuality(limit);
        expect(await repo.quality(), limit);
      });
    }
  });
}
