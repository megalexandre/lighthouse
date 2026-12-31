import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../api/client_info.dart';
import '../../../api/http_adapter.dart';
import '../../../api/localization.dart';
import '../../../api/models/culture_dto.dart';
import '../../../api/models/user_configuration.dart';
import '../../../api/users.dart';
import '../../../core/failure.dart';
import '../../../core/log.dart';
import '../../../core/storage.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/data/session.dart';
import '../../auth/data/session_client.dart';
import '../../server/application/connection_controller.dart';
import '../../streaming/domain/bitrate.dart';
import '../../streaming/domain/quality_choice.dart';

/// The user's playback settings. Languages, subtitles and autoplay live on
/// the server (every client of that user follows them); the quality is
/// this device's (it depends on its network).
abstract interface class SettingsRepository {
  Future<UserConfiguration> userConfiguration();

  /// Changes the given fields on the server, keeping every other setting.
  Future<UserConfiguration> updateUserConfiguration({
    String? audioLanguage,
    String? subtitleLanguage,
    SubtitlePlaybackMode? subtitleMode,
    bool? nextEpisodeAutoPlay,
  });

  Future<List<CultureDto>> languages();

  Future<QualityChoice> quality();
  Future<void> setQuality(QualityChoice quality);

  /// Which swipes the player answers on touch (this device's).
  Future<SwipeSettings> swipes();
  Future<void> setSwipes(SwipeSettings swipes);

  /// Whether downloads wait for Wi-Fi (this device's; a phone's).
  Future<bool> downloadsWifiOnly();
  Future<void> setDownloadsWifiOnly({required bool wifiOnly});
}

/// The player's swipes on touch, both on unless turned off: up and down
/// for brightness (left half) and volume (right half), and sideways to
/// seek.
@immutable
class SwipeSettings {
  const SwipeSettings({this.levels = true, this.seek = true});

  final bool levels;
  final bool seek;

  SwipeSettings copyWith({bool? levels, bool? seek}) =>
      SwipeSettings(levels: levels ?? this.levels, seek: seek ?? this.seek);

  @override
  bool operator ==(Object other) =>
      other is SwipeSettings && other.levels == levels && other.seek == seek;

  @override
  int get hashCode => Object.hash(levels, seek);
}

/// Empty language = "no preference" (the server's own value for it).
const noLanguage = '';

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  final session = ref.watch(
    authControllerProvider.select((auth) => auth.value?.session),
  );
  final store = ref.watch(keyValueStoreProvider);
  if (session == null) return SignedOutSettingsRepository(store);
  // Read now, not when a call finishes: by then this provider may be gone
  // (signed out mid-playback), and its ref with it.
  final client = ref.read(clientInfoProvider.future);
  final auth = ref.read(authControllerProvider.notifier);
  final connection = ref.read(connectionProvider.notifier);
  return JellyfinSettingsRepository(
    session,
    () => client,
    store,
    onUnauthorized: auth.sessionExpired,
    onReachability: connection.report,
    adapter: ref.read(httpAdapterProvider),
  );
});

/// The device-local part, shared by the signed-in and signed-out versions.
mixin _LocalSettings {
  KeyValueStore get store;

  static const key = 'playback_settings';

  /// What is stored, as a JSON object. Anything else (broken JSON, a list,
  /// a value from another version of the app) counts as nothing stored:
  /// playback must not fail over it, and the next save writes it anew.
  Future<Map<String, dynamic>> _read() async {
    final raw = await store.read(key);
    if (raw == null) return {};
    try {
      if (jsonDecode(raw) case final Map<String, dynamic> settings) {
        return settings;
      }
    } on FormatException {
      // Logged below, as any other unreadable value.
    }
    log.warning('settings', 'ignoring stored playback settings: not an object');
    return {};
  }

  static const _quality = 'maxStreamingBitrate';

  /// Stored as the limit in bits per second, null for none: what the app
  /// wrote before it had [AutomaticQuality], so a choice made then holds.
  /// Nothing stored is automatic.
  Future<QualityChoice> quality() async {
    final settings = await _read();
    if (!settings.containsKey(_quality)) return const AutomaticQuality();
    switch (settings[_quality]) {
      case null:
        return const MaximumQuality();
      case final int bits when bits > 0:
        return LimitedQuality(Bitrate(bits));
      default:
        log.warning('settings', 'ignoring a stored quality that is no limit');
        return const AutomaticQuality();
    }
  }

  Future<void> setQuality(QualityChoice quality) async {
    final settings = await _read();
    switch (quality) {
      case AutomaticQuality():
        settings.remove(_quality);
      case MaximumQuality():
        settings[_quality] = null;
      case LimitedQuality(:final bitrate):
        settings[_quality] = bitrate.bitsPerSecond;
    }
    await store.write(key, jsonEncode(settings));
  }

  /// Anything but false (nothing stored, another type) leaves one on.
  Future<SwipeSettings> swipes() async {
    final settings = await _read();
    return SwipeSettings(
      levels: settings['swipeLevels'] != false,
      seek: settings['swipeSeek'] != false,
    );
  }

  Future<void> setSwipes(SwipeSettings swipes) async {
    final settings = await _read()
      ..['swipeLevels'] = swipes.levels
      ..['swipeSeek'] = swipes.seek;
    await store.write(key, jsonEncode(settings));
  }

  /// On unless turned off: films take gigabytes, and mobile data costs.
  Future<bool> downloadsWifiOnly() async =>
      (await _read())['downloadsWifiOnly'] != false;

  Future<void> setDownloadsWifiOnly({required bool wifiOnly}) async {
    final settings = await _read()
      ..['downloadsWifiOnly'] = wifiOnly;
    await store.write(key, jsonEncode(settings));
  }
}

class JellyfinSettingsRepository
    with _LocalSettings
    implements SettingsRepository {
  JellyfinSettingsRepository(
    Session session,
    Future<ClientInfo> Function() client,
    this.store, {
    required void Function() onUnauthorized,
    ReachabilityListener? onReachability,
    HttpClientAdapter? adapter,
  }) : _client = SessionClient(
         session,
         client,
         onUnauthorized: onUnauthorized,
         onReachability: onReachability,
         adapter: adapter,
       );

  final SessionClient _client;
  @override
  final KeyValueStore store;

  @override
  Future<UserConfiguration> userConfiguration() => _client.call(
    (api) async => UserConfiguration.fromJson(await api.myConfigurationJson()),
  );

  @override
  Future<UserConfiguration> updateUserConfiguration({
    String? audioLanguage,
    String? subtitleLanguage,
    SubtitlePlaybackMode? subtitleMode,
    bool? nextEpisodeAutoPlay,
  }) => _client.call((api) async {
    // Read-modify-write: the server replaces the whole configuration,
    // so everything the app does not model is sent back untouched.
    final json = await api.myConfigurationJson();
    if (audioLanguage != null) {
      json['AudioLanguagePreference'] = audioLanguage;
      // With PlayDefaultAudioTrack on, the server plays the file's default
      // track whatever the preference: choosing a language means playing
      // it; "the file's default" means the opposite.
      json['PlayDefaultAudioTrack'] = audioLanguage == noLanguage;
    }
    if (subtitleLanguage != null) {
      json['SubtitleLanguagePreference'] = subtitleLanguage;
    }
    if (subtitleMode != null) {
      json['SubtitleMode'] = UserConfiguration(subtitleMode: subtitleMode)
          .toJson()['SubtitleMode'];
    }
    if (nextEpisodeAutoPlay != null) {
      json['EnableNextEpisodeAutoPlay'] = nextEpisodeAutoPlay;
    }
    await api.updateConfiguration(_client.userId, json);
    return UserConfiguration.fromJson(json);
  });

  @override
  Future<List<CultureDto>> languages() => _client.call((api) async {
    final all = await api.cultures();
    return [
      for (final c in all)
        if (c.threeLetterIsoLanguageName case final String code
            when code.isNotEmpty)
          c,
    ]..sort((a, b) => a.displayName.compareTo(b.displayName));
  });
}

class SignedOutSettingsRepository
    with _LocalSettings
    implements SettingsRepository {
  SignedOutSettingsRepository(this.store);

  @override
  final KeyValueStore store;

  @override
  Future<UserConfiguration> userConfiguration() =>
      Future.error(const Unauthorized());

  @override
  Future<UserConfiguration> updateUserConfiguration({
    String? audioLanguage,
    String? subtitleLanguage,
    SubtitlePlaybackMode? subtitleMode,
    bool? nextEpisodeAutoPlay,
  }) => Future.error(const Unauthorized());

  @override
  Future<List<CultureDto>> languages() => Future.error(const Unauthorized());
}
