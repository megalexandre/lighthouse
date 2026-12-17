import 'dart:async';

/// Where the player is, for [endedOrStalled].
typedef PlayState = ({Duration position, Duration duration, bool buffering});

/// The end of playback: when [completed] says so, or when playback waits
/// for data just before the end and stays there (the end, as far as the
/// user can tell; once per wait). For the browser, where the server's
/// HLS playlist can list a last segment shorter than a frame (6.023 s cut
/// in 3 s pieces: 3 + 3 + 0.023) that ffmpeg folded into the one before.
/// Asked for it, the server takes it for a seek, restarts the transcode
/// and sends earlier video again; hls.js then waits for ever, and the
/// player's own "completed" never comes.
Stream<void> endedOrStalled(
  Stream<void> completed,
  Stream<bool> buffering,
  PlayState Function() state, {
  Duration near = const Duration(seconds: 1),
  Duration patience = const Duration(milliseconds: 1500),
}) {
  late final StreamController<void> ends;
  StreamSubscription<void>? done;
  StreamSubscription<bool>? subscription;
  Timer? wait;
  ends = StreamController<void>.broadcast(
    onListen: () {
      done = completed.listen(ends.add);
      subscription = buffering.listen((waiting) {
        wait?.cancel();
        if (!waiting) return;
        wait = Timer(patience, () {
          final now = state();
          final left = now.duration - now.position;
          if (now.buffering && now.duration > Duration.zero && left < near) {
            ends.add(null);
          }
        });
        // The player is gone (disposed): so is this.
      }, onDone: () => unawaited(ends.close()));
    },
    onCancel: () {
      wait?.cancel();
      unawaited(done?.cancel());
      unawaited(subscription?.cancel());
    },
  );
  return ends.stream;
}
