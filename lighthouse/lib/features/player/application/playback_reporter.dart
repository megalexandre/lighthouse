import 'dart:async';

import '../../../api/models/playback_report.dart';
import '../../../core/failure.dart';
import '../../../core/log.dart';
import '../../../core/ticks.dart';
import '../data/playback_plan.dart';
import '../data/playback_repository.dart';

/// Where a playback is, as the reports tell it.
typedef PlaybackStatus = ({
  Duration position,
  bool paused,
  int? audioStreamIndex,
  int? subtitleStreamIndex,
  double volume,
  bool muted,
});

/// Tells the server how one playback goes: started, where it is every
/// [interval] and at every pause / resume, and where it stopped (the
/// resume point). A failed report is logged and dropped: it must never
/// interrupt playback.
///
/// Reports go one at a time: for each one the server reads the item's user
/// data, changes it and saves all of it, so two at once can undo each other.
/// At the end of a stream mpv pauses (a progress) and completes (the stop)
/// together, and the progress saved last put the episode back to unwatched.
class PlaybackReporter {
  PlaybackReporter(
    this._repository,
    this._plan, {
    required this.status,
    this.interval = const Duration(seconds: 10),
    this.onStopUnsent,
  });

  /// Gets a stop report that could not reach the server (it holds the
  /// resume point, so it is kept and sent later).
  final void Function(PlaybackStopInfo report)? onStopUnsent;

  final PlaybackRepository _repository;
  final PlaybackPlan _plan;

  /// Read at each report.
  final PlaybackStatus Function() status;
  final Duration interval;

  Timer? _timer;
  bool _started = false;
  Future<void>? _stopped;

  /// The last report asked for; the next one waits for it.
  Future<void> _last = Future.value();

  Future<void> start() async {
    if (_started) return;
    _started = true;
    await _inTurn(() => _send(_repository.reportStart(_progress())));
    _timer = Timer.periodic(interval, (_) => unawaited(progress()));
  }

  /// Reports the current position now (also called on pause / resume).
  /// One still waiting for its turn when the stop comes is not sent.
  Future<void> progress() async {
    if (!_started || _stopped != null) return;
    await _inTurn(() async {
      if (_stopped != null) return;
      await _send(_repository.reportProgress(_progress()));
    });
  }

  /// Reports the stop once; later calls wait for that same report. [at]
  /// overrides the position: at the end of the media it is the length,
  /// since the player's own position may already have moved on.
  Future<void> stop({bool failed = false, Duration? at}) =>
      _stopped ??= _stop(failed: failed, at: at);

  Future<void> _stop({required bool failed, Duration? at}) {
    _timer?.cancel();
    if (!_started) return Future.value();
    // The position now, not when its turn comes: by then the engine may
    // have moved on or gone.
    final report = PlaybackStopInfo(
      itemId: _plan.item.id,
      mediaSourceId: _plan.source.id,
      playSessionId: _plan.playSessionId,
      positionTicks: durationToTicks(at ?? status().position),
      failed: failed,
    );
    return _inTurn(() async {
      try {
        await _repository.reportStopped(report);
      } on ServerUnreachable catch (e) {
        log.warning('player', 'stop report kept until the server is back', e);
        onStopUnsent?.call(report);
      } on Failure catch (e) {
        log.warning('player', 'stop report failed', e);
      }
    });
  }

  /// Runs [send] once every report asked for before it has finished.
  Future<void> _inTurn(Future<void> Function() send) {
    final before = _last;
    return _last = () async {
      // An error was already given to whoever awaited that report.
      await before.catchError((Object _) {});
      await send();
    }();
  }

  PlaybackProgressInfo _progress() {
    final now = status();
    return PlaybackProgressInfo(
      itemId: _plan.item.id,
      mediaSourceId: _plan.source.id,
      playSessionId: _plan.playSessionId,
      positionTicks: durationToTicks(now.position),
      isPaused: now.paused,
      isMuted: now.muted,
      volumeLevel: now.volume.round(),
      playMethod: _plan.method,
      audioStreamIndex: now.audioStreamIndex,
      // The server's "none" is -1.
      subtitleStreamIndex: now.subtitleStreamIndex ?? -1,
    );
  }

  Future<void> _send(Future<void> report) async {
    try {
      await report;
    } on Failure catch (e) {
      log.warning('player', 'playback report failed', e);
    }
  }
}
