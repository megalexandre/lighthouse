import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../api/models/base_item_dto.dart';
import '../../../core/failure.dart';
import '../../../core/log.dart';
import '../../auth/application/auth_controller.dart';
import '../../downloads/application/downloads_providers.dart';
import '../../downloads/application/local_media.dart';
import '../../library/application/library_providers.dart';
import '../../library/data/library_repository.dart';
import '../../offline/application/watch_log_controller.dart';
import '../../offline/data/offline_library.dart';
import '../../settings/application/settings_providers.dart';
import '../../streaming/application/streaming_advisor.dart';
import '../../streaming/domain/network_sample.dart';
import '../../streaming/domain/quality_choice.dart';
import '../../streaming/domain/stream_health.dart';
import '../data/audio_focus.dart';
import '../data/media_controls.dart';
import '../data/playback_plan.dart';
import '../data/playback_repository.dart';
import '../data/player_engine.dart';
import '../data/tracks.dart';
import 'play_queue.dart';
import 'playback_reporter.dart';
import 'player_carry_over.dart';
import 'system_media.dart';

/// What to play: an item, from a position (zero = from the start).
typedef PlayRequest = ({String itemId, Duration start});

/// A playback in progress.
@immutable
class PlayerSession {
  const PlayerSession({
    required this.item,
    required this.plan,
    required this.engine,
    this.audioStreamIndex,
    this.subtitleStreamIndex,
    this.ended = false,
    this.interruptedAt,
  });

  final BaseItemDto item;
  final PlaybackPlan plan;
  final PlayerEngine engine;

  /// The tracks shown now, as server indexes; null subtitle = none.
  final int? audioStreamIndex;
  final int? subtitleStreamIndex;

  /// Played to the end; the screen closes.
  final bool ended;

  /// The stream stopped short of the end, here (the connection was lost):
  /// the screen offers to resume from there.
  final Duration? interruptedAt;

  PlayerSession copyWith({
    PlaybackPlan? plan,
    int? Function()? audioStreamIndex,
    int? Function()? subtitleStreamIndex,
    bool? ended,
    Duration? Function()? interruptedAt,
  }) => PlayerSession(
    item: item,
    plan: plan ?? this.plan,
    engine: engine,
    audioStreamIndex: audioStreamIndex == null
        ? this.audioStreamIndex
        : audioStreamIndex(),
    subtitleStreamIndex: subtitleStreamIndex == null
        ? this.subtitleStreamIndex
        : subtitleStreamIndex(),
    ended: ended ?? this.ended,
    interruptedAt: interruptedAt == null ? this.interruptedAt : interruptedAt(),
  );
}

final playerControllerProvider = AsyncNotifierProvider.autoDispose
    .family<PlayerController, PlayerSession, PlayRequest>(PlayerController.new);

/// Runs one playback: asks the server how to play, opens the stream,
/// switches tracks, reports progress, and stops cleanly (resume point
/// saved) on [stop], at the end of the media, or when the screen goes.
///
/// An album plays through here, one song after the other on the same
/// engine: with the phone's screen off there are no frames, so nothing a
/// widget or a route does can start the next song.
class PlayerController extends AsyncNotifier<PlayerSession> {
  PlayerController(this.request);

  final PlayRequest request;

  /// Previous restarts the current item when past this point, as music
  /// players do; before it, it goes to the previous item.
  static const restartThreshold = Duration(seconds: 3);

  PlaybackReporter? _reporter;
  PlayerEngine? _engine;
  SystemMedia? _system;

  /// The songs around the one playing; null for video.
  ProviderSubscription<Future<Neighbors>>? _neighbors;

  /// A song on its way ([playInstead]), and one that could not be started.
  bool _changing = false;
  BaseItemDto? _failed;
  final _subscriptions = <StreamSubscription<Object?>>[];

  /// The advisor's, on the stream now playing.
  StreamSubscription<NetworkSample>? _loading;
  StreamSubscription<StreamLook>? _watching;

  /// How far the stream is loaded. From the engine's events: in a browser
  /// its own value stays behind while the video waits for data.
  Duration _loadedTo = Duration.zero;

  /// A new stream on its way ([_restart]).
  Future<void>? _restarting;

  /// The last position seen while playing: after the stream ends, the
  /// player's own position no longer tells where it stopped.
  Duration _lastPosition = Duration.zero;

  /// The subtitle [toggleSubtitles] brings back.
  int? _lastSubtitle;

  /// The session as last published; read by the reporter, which may run
  /// while the provider is being disposed (when `state` is off limits).
  PlayerSession? _session;

  void _publish(PlayerSession session) {
    _session = session;
    if (ref.mounted) state = AsyncData(session);
  }

  StreamingAdvisor get _advisor => ref.read(streamingAdvisorProvider);

  LocalMedia get _local => ref.read(localMediaProvider);

  PlaybackRepository get _repository => ref.read(playbackRepositoryProvider);

  String get _baseUrl =>
      ref.read(authControllerProvider).value?.session?.server.url ?? '';

  @override
  Future<PlayerSession> build() async {
    ref.onDispose(_release);
    final item = await _local.item(request.itemId);
    // Known by now when the item's page was open. Not for a song: it needs
    // little, and should start at once; nor for a download.
    if (item.type != BaseItemKind.audio && !await _local.has(item.id)) {
      if (!ref.mounted) throw const PlayerError('closed while starting');
      _advisor.lookAtNetwork();
    }
    final plan = await _prepare(item, start: request.start);
    if (!ref.mounted) throw const PlayerError('closed while starting');

    final engine = _engine = ref.read(playerEngineFactoryProvider)();
    _subscriptions
      ..add(
        // Pause / resume: report right away, not at the next tick.
        engine.playingStream.distinct().skip(1).listen((_) {
          unawaited(_reporter?.progress());
        }),
      )
      ..add(engine.positionStream.listen((p) => _lastPosition = p))
      ..add(engine.bufferStream.listen((to) => _loadedTo = to))
      ..add(engine.completedStream.listen((_) => unawaited(_ended())));
    _system = SystemMedia(
      engine,
      focus: ref.read(audioFocusProvider),
      controls: ref.read(mediaControlsProvider),
      turns: ref.read(playerTurnsProvider),
      onNext: _nextSong,
      onPrevious: _previousSong,
      onPlay: () => _session?.interruptedAt == null
          ? engine.play()
          : resumeAfterInterruption(),
    );
    ref.listen(
      playerLockProvider,
      (_, locked) => _system?.locked = locked,
      fireImmediately: true,
    );

    // The volume and mute the user left the last item at.
    final sound = ref.read(playerSoundProvider);
    if (sound != PlayerSoundNotifier.initial) {
      await engine.setVolume(sound.volume);
      await engine.setMuted(sound.muted);
    }
    return _play(engine, plan);
  }

  Future<PlayerSession> _play(PlayerEngine engine, PlaybackPlan plan) async {
    final item = plan.item;
    await _open(engine, plan);
    var session = PlayerSession(item: item, plan: plan, engine: engine);
    session = _session = await _applyInitialTracks(session);
    if (!ref.mounted) throw const PlayerError('closed while starting');
    _startReporting(session);
    _logDiagnostics(engine, item);
    _followSong(item);
    return session;
  }

  /// Tells the system what plays, and looks up the songs around it.
  void _followSong(BaseItemDto item) {
    final library = ref.read(libraryRepositoryProvider);
    final art = library.imageUrl(item, maxWidth: 512);
    unawaited(_followWithArt(item, art));
    _neighbors?.close();
    _neighbors = null;
    if (item.type != BaseItemKind.audio) return;
    final neighbors = _neighbors = ref.listen(
      playNeighborsProvider(item.id).future,
      (_, _) {},
    );
    unawaited(() async {
      final around = await neighbors.read();
      if (ref.mounted && identical(_neighbors, neighbors)) {
        _system?.setHasNext(hasNext: around.next != null);
      }
    }());
  }

  /// A picture kept beside a download is a file to the system.
  Future<void> _followWithArt(BaseItemDto item, Uri? art) async {
    if (art == null || art.scheme != storedPictureScheme) {
      _system?.follow(item, art: art);
      return;
    }
    final [itemId, name] = art.pathSegments;
    final store = ref.read(downloadStoreProvider);
    _system?.follow(item);
    final file = await store?.locate(itemId, name);
    if (ref.mounted && _session?.item.id == item.id) {
      _system?.follow(item, art: file);
    }
  }

  /// Plays the song [item] in place of the current one, whose place is
  /// saved.
  Future<void> playInstead(BaseItemDto item) async {
    final engine = _engine;
    if (engine == null || _changing) return;
    _changing = true;
    _failed = null;
    _system?.changing();
    try {
      await stop();
      final plan = await _prepare(item);
      if (!ref.mounted) return;
      _lastPosition = Duration.zero;
      // As with a new engine: the speed is the last song's only.
      if (engine.rate != 1) await engine.setRate(1);
      _publish(await _play(engine, plan));
    } on Object catch (e, stack) {
      if (!ref.mounted) return;
      log.warning('player', 'could not go on to "${item.name}"', e);
      _failed = item;
      _system?.end();
      state = AsyncError(e, stack);
    } finally {
      _changing = false;
    }
  }

  /// After an error: the song that could not be started, or the whole
  /// playback again.
  void retry() {
    final failed = _failed;
    if (failed == null) return ref.invalidateSelf();
    state = const AsyncLoading();
    unawaited(playInstead(failed));
  }

  Future<void> _nextSong() async {
    final next = (await _neighbors?.read())?.next;
    if (next != null && ref.mounted) await playInstead(next);
  }

  Future<void> _previousSong() async {
    final engine = _engine;
    if (engine == null) return;
    final previous = engine.position > restartThreshold
        ? null
        : (await _neighbors?.read())?.previous;
    if (!ref.mounted) return;
    await (previous == null
        ? engine.seek(Duration.zero)
        : playInstead(previous));
  }

  /// The file on this device when [item] was downloaded; else asks the
  /// server for a stream of the quality the advisor says.
  Future<PlaybackPlan> _prepare(
    BaseItemDto item, {
    Duration start = Duration.zero,
    int? audioStreamIndex,
    int? subtitleStreamIndex,
    String? mediaSourceId,
  }) async {
    // Read before the wait: the player may be closed meanwhile.
    final repository = _repository;
    final advisor = _advisor;
    final local = await _local.plan(
      item,
      start: start,
      audioStreamIndex: audioStreamIndex,
      subtitleStreamIndex: subtitleStreamIndex,
    );
    // Asked for by its source, another version of it is not this file.
    if (local != null &&
        (mediaSourceId == null || mediaSourceId == local.source.id)) {
      return local;
    }
    final limit = await advisor.qualityLimit(
      song: item.type == BaseItemKind.audio,
    );
    return repository.prepare(
      item,
      start: start,
      audioStreamIndex: audioStreamIndex,
      subtitleStreamIndex: subtitleStreamIndex,
      mediaSourceId: mediaSourceId,
      limit: limit,
    );
  }

  /// Opens [plan]'s stream, at [start] when that is not the plan's.
  Future<void> _open(
    PlayerEngine engine,
    PlaybackPlan plan, {
    Duration? start,
  }) async {
    final advisor = _advisor;
    final buffer = await advisor.bufferFor(plan.bitrate);
    if (!ref.mounted) throw const PlayerError('closed while starting');
    log.info(
      'player',
      '${plan.item.type.name} "${plan.item.name}": ${plan.method.name}, '
          'from ${plan.start}, audio ${plan.audioStreamIndex}, '
          'subtitle ${plan.subtitleStreamIndex}, '
          'limit ${plan.limit?.megabits ?? 'none'}, buffer $buffer, '
          '${plan.url.path}',
    );
    unawaited(_loading?.cancel());
    unawaited(_watching?.cancel());
    // A file on this device says nothing of the network.
    _loading = plan.local
        ? null
        : advisor.follow(
            engine.networkSamples,
            converted: plan.converted,
            plan: buffer,
          );
    try {
      await engine.open(
        plan.url,
        buffer: buffer,
        headers: plan.headers,
        start: start ?? plan.start,
        video: plan.item.type != BaseItemKind.audio,
      );
    } on Object catch (e) {
      log.error('player', 'could not open the stream', e);
      throw PlayerError('$e');
    }
    if (!ref.mounted || plan.local || plan.item.type == BaseItemKind.audio) {
      return;
    }
    _watching = advisor.watch(
      Stream.periodic(
        const Duration(seconds: 1),
        (_) => StreamLook(
          position: engine.position,
          loadedTo: _loadedTo,
          duration: engine.duration,
          playing: engine.playing,
          rate: engine.rate,
        ),
      ),
      bitrate: plan.roughBitrate,
      // Not one converted for another reason: no limit holds it back.
      limit: plan.converted ? plan.bitrate : null,
      onChange: () => unawaited(_adapt(plan)),
    );
  }

  /// Shows the tracks the plan starts with (the server's defaults or the
  /// ones asked for), so the player and the reports agree.
  Future<PlayerSession> _applyInitialTracks(PlayerSession session) async {
    final plan = session.plan;
    // In a transcode the server already put the right audio in.
    final audio = plan.audioStreamIndex;
    if (audio != null) {
      if (audioAction(plan, audio) case SelectTrack(:final mpvId)) {
        await session.engine.selectAudioTrack(mpvId);
      }
    }
    final subtitle = plan.subtitleStreamIndex;
    await _showSubtitle(session.engine, plan, subtitle);
    if (subtitle != null) _lastSubtitle = subtitle;
    return session.copyWith(
      audioStreamIndex: () => audio,
      subtitleStreamIndex: () => subtitle,
    );
  }

  Timer? _diagnostics;

  /// mpv's playback figures into the log: once it has settled (5 s), then
  /// every 30 s. What to look at when video is not smooth.
  void _logDiagnostics(PlayerEngine engine, BaseItemDto item) {
    _diagnostics?.cancel();
    if (item.type == BaseItemKind.audio) return;
    Future<void> write() async {
      final figures = await engine.diagnostics();
      if (figures.isEmpty) return;
      log.info(
        'player',
        'mpv: ${[for (final e in figures.entries) '${e.key}=${e.value}'].join(' ')}',
      );
    }

    _diagnostics = Timer(const Duration(seconds: 5), () {
      unawaited(write());
      _diagnostics = Timer.periodic(
        const Duration(seconds: 30),
        (_) => unawaited(write()),
      );
    });
  }

  void _startReporting(PlayerSession session) {
    final engine = session.engine;
    final log = ref.read(watchLogProvider.notifier);
    final item = session.item;
    final reporter = _reporter = PlaybackReporter(
      _repository,
      session.plan,
      keep: (position) => log.keepPlace(item, position),
      away: () => log.away,
      status: () {
        final now = _session ?? session;
        return (
          position: engine.position,
          paused: !engine.playing,
          audioStreamIndex: now.audioStreamIndex,
          subtitleStreamIndex: now.subtitleStreamIndex,
          volume: engine.volume,
          muted: engine.muted,
        );
      },
    );
    unawaited(reporter.start());
  }

  /// Switches to the audio track [streamIndex] (a server index).
  Future<void> selectAudio(int streamIndex) async {
    final session = state.value;
    if (session == null || session.audioStreamIndex == streamIndex) return;
    switch (audioAction(session.plan, streamIndex)) {
      case SelectTrack(:final mpvId):
        await session.engine.selectAudioTrack(mpvId);
        _update((s) => s.copyWith(audioStreamIndex: () => streamIndex));
      case _:
        await _restart(
          audio: streamIndex,
          subtitle: session.subtitleStreamIndex,
        );
    }
    unawaited(_reporter?.progress());
  }

  /// Shows the subtitle [streamIndex], or none when null.
  Future<void> selectSubtitle(int? streamIndex) async {
    final session = state.value;
    if (session == null || session.subtitleStreamIndex == streamIndex) return;
    if (streamIndex != null) _lastSubtitle = streamIndex;
    final action = subtitleAction(session.plan, streamIndex, baseUrl: _baseUrl);
    if (action is RestartStream) {
      await _restart(audio: session.audioStreamIndex, subtitle: streamIndex);
    } else {
      await _run(session.engine, action);
      _update((s) => s.copyWith(subtitleStreamIndex: () => streamIndex));
    }
    unawaited(_reporter?.progress());
  }

  /// Next audio track (A), or previous with [back] (Ctrl+A).
  Future<void> cycleAudio({bool back = false}) async {
    final session = state.value;
    if (session == null) return;
    final indexes = [for (final s in session.plan.audioStreams) s.index];
    final next = back
        ? cycleBack(indexes, session.audioStreamIndex)
        : cycle(indexes, session.audioStreamIndex);
    if (next != null) await selectAudio(next);
  }

  /// Next subtitle, "none" included (L), or previous with [back].
  Future<void> cycleSubtitles({bool back = false}) async {
    final session = state.value;
    if (session == null) return;
    final indexes = [for (final s in session.plan.subtitleStreams) s.index];
    if (indexes.isEmpty) return;
    final current = session.subtitleStreamIndex;
    await selectSubtitle(
      back
          ? cycleBack(indexes, current, includeNone: true)
          : cycle(indexes, current, includeNone: true),
    );
  }

  /// Subtitles off, or back on with the last one shown (S).
  Future<void> toggleSubtitles() async {
    final session = state.value;
    if (session == null || session.plan.subtitleStreams.isEmpty) return;
    if (session.subtitleStreamIndex != null) return selectSubtitle(null);
    await selectSubtitle(
      _lastSubtitle ?? session.plan.subtitleStreams.first.index,
    );
  }

  Future<void> setVolume(double volume) async {
    final engine = state.value?.engine;
    if (engine == null) return;
    await engine.setVolume(volume);
    if (engine.muted && volume > 0) await engine.setMuted(false);
    _rememberSound(engine);
  }

  /// Volume up / down by [delta] (0–100 scale).
  Future<void> changeVolume(double delta) async {
    final engine = state.value?.engine;
    if (engine != null) await setVolume((engine.volume + delta).clamp(0, 100));
  }

  Future<void> toggleMute() async {
    final engine = state.value?.engine;
    if (engine == null) return;
    await engine.setMuted(!engine.muted);
    _rememberSound(engine);
  }

  void _rememberSound(PlayerEngine engine) {
    if (ref.mounted) {
      ref
          .read(playerSoundProvider.notifier)
          .set(volume: engine.volume, muted: engine.muted);
    }
  }

  /// Plays in the quality [choice] from here on, this item and the next
  /// ones: the same setting as in Settings.
  Future<void> selectQuality(QualityChoice choice) async {
    if (await ref.read(qualityProvider.future) == choice) return;
    await ref.read(qualityProvider.notifier).set(choice);
    if (!ref.mounted) return;
    final limit = await _advisor.qualityLimit(song: false);
    final session = _session;
    if (!ref.mounted || session == null) return;
    if (!session.plan.changesWithin(limit?.bitrate)) return;
    await _restart(
      audio: session.audioStreamIndex,
      subtitle: session.subtitleStreamIndex,
    );
  }

  /// The advisor would have another quality than [plan]'s. What goes wrong
  /// is only logged: the stream plays on, and the advisor keeps watching.
  Future<void> _adapt(PlaybackPlan plan) async {
    final session = _session;
    if (!ref.mounted ||
        session == null ||
        !identical(session.plan, plan) ||
        _restarting != null ||
        session.interruptedAt != null ||
        !session.engine.playing) {
      return;
    }
    try {
      await _restart(
        audio: session.audioStreamIndex,
        subtitle: session.subtitleStreamIndex,
        adapting: true,
      );
    } on Object catch (e) {
      log.warning('player', 'could not change the quality', e);
    }
  }

  /// A new stream from the server at the same place, with other tracks (a
  /// transcode carries only the tracks it was made with) or in another
  /// quality. One at a time. [adapting]: the app's own idea, dropped when it
  /// turns out not to be worth it.
  Future<void> _restart({
    int? audio,
    int? subtitle,
    Duration? at,
    bool adapting = false,
  }) async {
    while (_restarting != null) {
      await _restarting;
    }
    final done = Completer<void>();
    _restarting = done.future;
    try {
      await _reopen(
        audio: audio,
        subtitle: subtitle,
        at: at,
        adapting: adapting,
      );
    } finally {
      _restarting = null;
      done.complete();
    }
  }

  Future<void> _reopen({
    required int? audio,
    required int? subtitle,
    required Duration? at,
    required bool adapting,
  }) async {
    if (!ref.mounted) return;
    final session = state.value;
    if (session == null) return;
    final engine = session.engine;
    final position = at ?? engine.position;
    // The new stream first: if the server cannot give one, the old stream
    // keeps playing and keeps being reported (stopping the reporter first
    // lost the place on the server).
    final plan = await _prepare(
      session.item,
      start: position,
      audioStreamIndex: audio,
      subtitleStreamIndex: subtitle ?? -1,
      mediaSourceId: session.plan.source.id,
    );
    if (!ref.mounted) return;
    if (adapting) {
      if (!plan.converted && !session.plan.converted) {
        // The same file again: the server cannot convert it.
        log.info('player', 'no smaller stream from this server');
        unawaited(_watching?.cancel());
        return;
      }
      // Paused meanwhile: opening it would play.
      if (!engine.playing) return;
    }
    final rate = engine.rate;
    await _reporter?.stop();
    try {
      // It played on meanwhile, or was moved.
      await _open(engine, plan, start: at ?? engine.position);
      // A browser starts each stream at normal speed.
      if (rate != 1) await engine.setRate(rate);
    } catch (_) {
      // Whatever mpv now plays, the server hears about it again.
      if (ref.mounted) _startReporting(session);
      rethrow;
    }
    final next = session.copyWith(
      plan: plan,
      audioStreamIndex: () => audio,
      subtitleStreamIndex: () => subtitle,
      interruptedAt: () => null,
    );
    // Subtitles that are files on their own still have to be added.
    if (subtitle != null &&
        subtitleAction(plan, subtitle, baseUrl: _baseUrl) is AddSubtitle) {
      await _showSubtitle(engine, plan, subtitle);
    }
    _publish(next);
    _startReporting(next);
  }

  Future<void> _showSubtitle(
    PlayerEngine engine,
    PlaybackPlan plan,
    int? index,
  ) async {
    final action = subtitleAction(plan, index, baseUrl: _baseUrl);
    if (action is! RestartStream) await _run(engine, action);
  }

  Future<void> _run(PlayerEngine engine, TrackAction action) =>
      switch (action) {
        SelectTrack(:final mpvId) => engine.selectSubtitleTrack(mpvId),
        HideSubtitles() => engine.selectSubtitleTrack('no'),
        AddSubtitle(:final url, :final title, :final language) =>
          engine.addSubtitle(url, title: title, language: language),
        RestartStream() => Future.value(),
      };

  void _update(PlayerSession Function(PlayerSession) change) {
    final session = _session;
    if (session != null) _publish(change(session));
  }

  /// Pauses and saves the resume point. The screen awaits this before
  /// closing, so the page it returns to shows the new position.
  Future<void> stop() async {
    await _engine?.pause();
    await _reporter?.stop();
    _invalidateWatchState();
  }

  Future<void> _ended() async {
    final length = _engine?.duration ?? Duration.zero;
    final stoppedAt = _lastPosition;
    if (length > Duration.zero && !reachedTheEnd(stoppedAt, length)) {
      // Not the end: the stream broke off (server or network gone).
      // Keep the place, do not mark it watched, offer to resume.
      log.warning('player', 'stream ended at $stoppedAt of $length');
      await _reporter?.stop(at: stoppedAt);
      _update((s) => s.copyWith(interruptedAt: () => stoppedAt));
      return;
    }
    // Played to the end: report the end, so the server marks it watched
    // whatever position mpv shows after EOF.
    await _reporter?.stop(at: length > Duration.zero ? length : null);
    _invalidateWatchState();
    if (!ref.mounted) return;
    // An album always plays on (episodes do through the screen, which
    // knows whether the user wants it).
    final next = (await _neighbors?.read())?.next;
    if (!ref.mounted) return;
    if (next != null) return playInstead(next);
    _system?.end();
    _update((s) => s.copyWith(ended: true));
  }

  /// After a lost connection: a new stream from where it stopped.
  Future<void> resumeAfterInterruption() async {
    final session = state.value;
    final at = session?.interruptedAt;
    if (session == null || at == null) return;
    // Maybe on another network by now.
    if (session.item.type != BaseItemKind.audio) _advisor.lookAtNetwork();
    await _restart(
      audio: session.audioStreamIndex,
      subtitle: session.subtitleStreamIndex,
      at: at,
    );
  }

  /// The item's position / watched state changed on the server.
  void _invalidateWatchState() {
    if (ref.mounted) ref.read(watchStateProvider.notifier).changed();
  }

  void _release() {
    _diagnostics?.cancel();
    unawaited(_loading?.cancel());
    unawaited(_watching?.cancel());
    for (final s in _subscriptions) {
      unawaited(s.cancel());
    }
    _system?.dispose();
    final engine = _engine;
    final reporter = _reporter;
    // Closed without stop() (e.g. the window): still save the position,
    // read before the engine goes.
    unawaited(() async {
      await reporter?.stop();
      await engine?.dispose();
    }());
  }
}

/// Whether a stream that stopped at [position] of [length] played to its
/// end, rather than broke off: within the last 10 s, or past 95 %.
bool reachedTheEnd(Duration position, Duration length) =>
    position >= length - const Duration(seconds: 10) ||
    position.inMilliseconds >= length.inMilliseconds * 0.95;
