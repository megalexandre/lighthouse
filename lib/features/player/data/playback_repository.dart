import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../api/books.dart';
import '../../../api/client_info.dart';
import '../../../api/http_adapter.dart';
import '../../../api/jellyfin_api.dart';
import '../../../api/models/base_item_dto.dart';
import '../../../api/models/media_stream.dart';
import '../../../api/models/playback_info_dto.dart';
import '../../../api/models/playback_report.dart';
import '../../../api/models/user_item_data_dto.dart';
import '../../../api/playback.dart';
import '../../../api/users.dart';
import '../../../core/failure.dart';
import '../../../core/log.dart';
import '../../../core/platform.dart';
import '../../../core/ticks.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/data/session.dart';
import '../../auth/data/session_client.dart';
import '../../server/application/connection_controller.dart';
import '../../streaming/domain/bitrate.dart';
import '../../streaming/domain/quality_policy.dart';
import 'device_profile.dart';
import 'playback_plan.dart';

/// Starting playback and telling the server how it goes. Every method
/// throws a [Failure].
abstract interface class PlaybackRepository {
  /// Asks the server how to play [item] and picks the stream, with the
  /// given tracks (server indexes; subtitle -1 = none) or the defaults.
  /// The server takes the tracks only along with the [mediaSourceId] they
  /// belong to (12.4, MediaInfoHelper): a stream asked for again passes
  /// its source's. No stream takes more than [limit] (null: no limit),
  /// unless it is only advised and the server cannot convert.
  Future<PlaybackPlan> prepare(
    BaseItemDto item, {
    Duration start,
    int? audioStreamIndex,
    int? subtitleStreamIndex,
    String? mediaSourceId,
    QualityLimit? limit,
  });

  Future<void> reportStart(PlaybackProgressInfo info);
  Future<void> reportProgress(PlaybackProgressInfo info);

  /// Saves the resume point (or marks watched near the end).
  Future<void> reportStopped(PlaybackStopInfo info);

  /// Marks [itemId] watched or not, by hand.
  Future<UserItemDataDto> setPlayed(String itemId, {required bool played});

  /// Sets where [itemId] was left, by hand: zero takes it off Continue
  /// watching (the server lists what has a place kept), and its old place
  /// puts it back.
  Future<UserItemDataDto> setPosition(String itemId, Duration position);

  /// Tile [index] of [itemId]'s seek-bar thumbnails (see TrickplayInfo):
  /// an encoded image.
  Future<Uint8List> trickplayTile(
    String itemId, {
    required String mediaSourceId,
    required int width,
    required int index,
  });
}

final playbackRepositoryProvider = Provider<PlaybackRepository>((ref) {
  final session = ref.watch(
    authControllerProvider.select((auth) => auth.value?.session),
  );
  if (session == null) return const SignedOutPlaybackRepository();
  // Read now, not when a call finishes: by then this provider may be gone
  // (signed out mid-playback), and its ref with it.
  final client = ref.read(clientInfoProvider.future);
  final auth = ref.read(authControllerProvider.notifier);
  final connection = ref.read(connectionProvider.notifier);
  return JellyfinPlaybackRepository(
    session,
    () => client,
    onUnauthorized: auth.sessionExpired,
    onReachability: connection.report,
    adapter: ref.read(httpAdapterProvider),
  );
});

class JellyfinPlaybackRepository implements PlaybackRepository {
  JellyfinPlaybackRepository(
    Session session,
    Future<ClientInfo> Function() client, {
    required void Function() onUnauthorized,
    ReachabilityListener? onReachability,
    HttpClientAdapter? adapter,
    this.browser = onWeb,
  }) : _client = SessionClient(
         session,
         client,
         onUnauthorized: onUnauthorized,
         onReachability: onReachability,
         adapter: adapter,
       );

  final SessionClient _client;

  /// Plays in a browser's `<video>`: [browserDeviceProfile], the token in
  /// the stream's URL, and no picking of the file's own tracks.
  final bool browser;

  @override
  Future<PlaybackPlan> prepare(
    BaseItemDto item, {
    Duration start = Duration.zero,
    int? audioStreamIndex,
    int? subtitleStreamIndex,
    String? mediaSourceId,
    QualityLimit? limit,
  }) => _client.call((api) async {
    Future<PlaybackPlan> within(Bitrate? most) => _prepare(
      api,
      item,
      start: start,
      audioStreamIndex: audioStreamIndex,
      subtitleStreamIndex: subtitleStreamIndex,
      mediaSourceId: mediaSourceId,
      limit: most,
    );
    if (limit == null || !limit.advised) return within(limit?.bitrate);
    try {
      final plan = await within(limit.bitrate);
      if (!plan.converted || await _mayConvert(api)) return plan;
    } on NotPlayable {
      // Asked again below: the limit may be all that was in the way.
    }
    log.info('player', 'the server cannot convert: the file as it is');
    return within(null);
  });

  /// Whether the server makes converted video for this user. It offers one
  /// all the same, and playing it fails (12.4: only when remuxing and
  /// converting audio are off too does it offer none). Yes when it does not
  /// say: most users may.
  Future<bool> _mayConvert(JellyfinApi api) async {
    try {
      return (await api.me()).policy?.enableVideoPlaybackTranscoding ?? true;
    } on Failure catch (e) {
      log.info('player', 'could not ask whether the user may convert: $e');
      return true;
    }
  }

  Future<PlaybackPlan> _prepare(
    JellyfinApi api,
    BaseItemDto item, {
    required Duration start,
    required int? audioStreamIndex,
    required int? subtitleStreamIndex,
    required String? mediaSourceId,
    required Bitrate? limit,
  }) async {
    final maxBitrate = limit?.bitsPerSecond;
    Future<PlaybackPlan> ask({
      int? audio,
      int? subtitle,
      String? source,
      bool transcode = false,
    }) async {
      final response = await api.playbackInfo(
        item.id,
        PlaybackInfoDto(
          userId: _client.userId,
          deviceProfile: browser
              ? browserDeviceProfile(maxStreamingBitrate: maxBitrate)
              : appDeviceProfile(maxStreamingBitrate: maxBitrate),
          maxStreamingBitrate: maxBitrate,
          startTimeTicks: start.inMicroseconds * 10,
          audioStreamIndex: audio,
          subtitleStreamIndex: subtitle,
          mediaSourceId: source,
          enableDirectPlay: transcode ? false : null,
          enableDirectStream: transcode ? false : null,
        ),
      );
      return planPlayback(
        item,
        response,
        baseUrl: _client.baseUrl,
        authorization: api.client.authorizationHeader(token: api.token),
        start: start,
        audioStreamIndex: audio,
        subtitleStreamIndex: subtitle,
        embeddedTracks: !browser,
        urlToken: browser ? api.token : null,
        limit: limit,
      );
    }

    var plan = await ask(
      audio: audioStreamIndex,
      subtitle: subtitleStreamIndex,
      source: mediaSourceId,
    );
    // Tracks asked for without their source are ignored: the server says
    // which it used (its defaults). Again, now that the source is known.
    final source = plan.source;
    if (mediaSourceId == null &&
        ((audioStreamIndex != null &&
                source.defaultAudioStreamIndex != audioStreamIndex) ||
            (subtitleStreamIndex != null &&
                source.defaultSubtitleStreamIndex != subtitleStreamIndex))) {
      plan = await ask(
        audio: audioStreamIndex,
        subtitle: subtitleStreamIndex,
        source: source.id,
      );
    }
    if (!browser || !_browserCannotPlay(plan)) return plan;
    // A stream made with those tracks in it: the audio mixed in, the
    // subtitle burned into the picture.
    return ask(
      audio: plan.audioStreamIndex,
      subtitle: plan.subtitleStreamIndex ?? -1,
      source: plan.source.id,
      transcode: true,
    );
  }

  /// Whether a browser would play [plan] with other tracks than its own:
  /// the file's audio is not the one chosen (the user's language, or
  /// asked for), or the subtitle is inside the file, not a file beside it.
  static bool _browserCannotPlay(PlaybackPlan plan) {
    if (plan.converted) return false;
    final audio = plan.audioStreamIndex;
    if (audio != null && audio != plan.playedAudioStreamIndex) return true;
    final subtitle = plan.subtitleStreamIndex;
    if (subtitle == null) return false;
    final stream = plan.subtitleStreams.where((s) => s.index == subtitle);
    return stream.isEmpty ||
        stream.first.deliveryMethod != SubtitleDeliveryMethod.external;
  }

  @override
  Future<void> reportStart(PlaybackProgressInfo info) =>
      _client.call((api) => api.reportPlaybackStart(info));

  @override
  Future<void> reportProgress(PlaybackProgressInfo info) =>
      _client.call((api) => api.reportPlaybackProgress(info));

  @override
  Future<void> reportStopped(PlaybackStopInfo info) =>
      _client.call((api) => api.reportPlaybackStopped(info));

  @override
  Future<UserItemDataDto> setPlayed(String itemId, {required bool played}) =>
      _client.call(
        (api) => played
            ? api.markPlayed(_client.userId, itemId)
            : api.markUnplayed(_client.userId, itemId),
      );

  @override
  Future<UserItemDataDto> setPosition(String itemId, Duration position) =>
      _client.call(
        (api) =>
            api.setPosition(_client.userId, itemId, durationToTicks(position)),
      );

  @override
  Future<Uint8List> trickplayTile(
    String itemId, {
    required String mediaSourceId,
    required int width,
    required int index,
  }) => _client.call(
    (api) => api.trickplayTile(
      itemId,
      mediaSourceId: mediaSourceId,
      width: width,
      index: index,
    ),
  );
}

/// While nobody is signed in (see SignedOutLibraryRepository).
class SignedOutPlaybackRepository implements PlaybackRepository {
  const SignedOutPlaybackRepository();

  Future<T> _fail<T>() => Future.error(const Unauthorized());

  @override
  Future<PlaybackPlan> prepare(
    BaseItemDto item, {
    Duration start = .zero,
    int? audioStreamIndex,
    int? subtitleStreamIndex,
    String? mediaSourceId,
    QualityLimit? limit,
  }) => _fail();

  @override
  Future<void> reportStart(PlaybackProgressInfo info) => _fail();

  @override
  Future<void> reportProgress(PlaybackProgressInfo info) => _fail();

  @override
  Future<void> reportStopped(PlaybackStopInfo info) => _fail();

  @override
  Future<UserItemDataDto> setPlayed(String itemId, {required bool played}) =>
      _fail();

  @override
  Future<UserItemDataDto> setPosition(String itemId, Duration position) =>
      _fail();

  @override
  Future<Uint8List> trickplayTile(
    String itemId, {
    required String mediaSourceId,
    required int width,
    required int index,
  }) => _fail();
}
