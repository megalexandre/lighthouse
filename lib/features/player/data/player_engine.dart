import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../../core/log.dart';
import '../../../core/platform.dart';
import '../../../core/system_certificates.dart';
import '../../streaming/domain/buffer_plan.dart';
import '../../streaming/domain/network_sample.dart';
import 'mpv.dart';
import 'stalled_end.dart';

/// The video player itself, behind an interface so screens and the
/// player controller can be tested with a fake. The real one is
/// [MediaKitEngine] (libmpv).
abstract interface class PlayerEngine {
  /// Opens [url] and starts playing at [start], keeping as much of it
  /// loaded as [buffer] says. Without [video], only its sound: a song's
  /// embedded cover is a video track too.
  Future<void> open(
    Uri url, {
    required BufferPlan buffer,
    Map<String, String> headers = const {},
    Duration start = Duration.zero,
    bool video = true,
  });

  Future<void> play();
  Future<void> pause();
  Future<void> playOrPause();
  Future<void> seek(Duration position);

  Duration get position;
  Duration get duration;
  bool get playing;

  Stream<Duration> get positionStream;
  Stream<Duration> get durationStream;
  Stream<bool> get playingStream;
  Stream<bool> get bufferingStream;

  /// How far the media is loaded (the seek bar shows it ahead of the
  /// position).
  Duration get buffer;
  Stream<Duration> get bufferStream;

  /// How the stream loads, while listened to. Silent when the engine cannot
  /// tell (a browser).
  Stream<NetworkSample> get networkSamples;

  /// Playback speed: 1 is normal.
  double get rate;
  Stream<double> get rateStream;
  Future<void> setRate(double rate);

  /// Fires once when the media plays to its end.
  Stream<void> get completedStream;

  /// Playback errors (cannot open, cannot decode...).
  Stream<String> get errorStream;

  /// mpv's id of the selected audio / subtitle track ("1", "2"...; "no"
  /// for none), and what the file says about it.
  EngineTrack get audioTrack;
  EngineTrack get subtitleTrack;

  /// Selects one of the file's own tracks by mpv id ("no": none).
  Future<void> selectAudioTrack(String mpvId);
  Future<void> selectSubtitleTrack(String mpvId);

  /// Loads a subtitle file and shows it.
  Future<void> addSubtitle(Uri url, {String? title, String? language});

  /// 0–100.
  double get volume;
  Stream<double> get volumeStream;
  Future<void> setVolume(double volume);

  bool get muted;
  Stream<bool> get mutedStream;
  Future<void> setMuted(bool muted);

  /// The picture. Empty for audio.
  Widget buildVideo();

  /// Raises the subtitles by [pixels] above their usual place (the
  /// player's controls are up: the lines stay clear of them).
  void setSubtitleLift(double pixels);

  /// How playback is really going (decoder, frame rates, dropped frames),
  /// for the log. Empty when the engine cannot tell.
  Future<Map<String, String>> diagnostics();

  Future<void> dispose();
}

/// A track as the player sees it.
typedef EngineTrack = ({String id, String? language, String? title});

/// How mpv is set up. The defaults are for a desktop; the integration
/// tests turn sound and hardware decoding off (CI has neither).
class PlayerOptions {
  const PlayerOptions({this.hardwareDecoding = true, this.audio = true});

  final bool hardwareDecoding;
  final bool audio;
}

final playerOptionsProvider = Provider<PlayerOptions>(
  (_) => const PlayerOptions(),
);

/// Makes a new engine for each playback.
final playerEngineFactoryProvider = Provider<PlayerEngine Function()>((ref) {
  final options = ref.watch(playerOptionsProvider);
  return () => MediaKitEngine(
    options,
    certificates: () => ref.read(systemCertificatesProvider.future),
  );
});

class MediaKitEngine implements PlayerEngine {
  MediaKitEngine(this.options, {this.certificates})
    : _player = Player(
        configuration: const PlayerConfiguration(title: 'Lighthouse'),
      ) {
    final completed = _player.stream.completed.where((done) => done);
    _completed = onWeb
        ? endedOrStalled(
            completed,
            _player.stream.buffering,
            () => (
              position: _player.state.position,
              duration: _player.state.duration,
              buffering: _player.state.buffering,
            ),
          ).map((_) => true)
        : completed;
    // mpv's own warnings and errors, for the log (hardware decoders it
    // probes and drops are expected noise at "error" level too).
    _mpvLog = _player.stream.log.listen((line) {
      if (line.level == 'error' || line.level == 'warn') {
        log.debug('mpv', '${line.prefix}: ${line.text.trim()}');
      }
    });
  }

  late final StreamSubscription<PlayerLog> _mpvLog;

  final PlayerOptions options;

  /// The file of trusted certificates ([systemCertificatesProvider]).
  final Future<String?> Function()? certificates;

  final Player _player;

  /// Only once there is a picture to show: without one media_kit leaves
  /// the video tracks off. With it, a song's cover would get a surface, and
  /// Android takes surfaces back in the background, where media_kit then
  /// seeks (an audible gap).
  VideoController? _video;
  late final Stream<bool> _completed;

  @override
  Future<void> open(
    Uri url, {
    required BufferPlan buffer,
    Map<String, String> headers = const {},
    Duration start = Duration.zero,
    bool video = true,
  }) async {
    if (video) {
      _video ??= VideoController(
        _player,
        configuration: VideoControllerConfiguration(
          enableHardwareAcceleration: options.hardwareDecoding,
        ),
      );
    }
    // Options from jellyfin-desktop's PlayerComponent.cpp that matter
    // for streaming from a server.
    await setMpvProperty(_player, 'hwdec', await _hwdec());
    // mpv does not check HTTPS certificates by default, yet the request
    // carries the session token (header, and api_key in subtitle URLs):
    // check them, with the system's CAs, as the API client (dio) does.
    await setMpvProperty(_player, 'tls-verify', 'yes');
    final certificates = await this.certificates?.call();
    if (certificates != null) {
      await setMpvProperty(_player, 'tls-ca-file', certificates);
    }
    if (!options.audio) await setMpvProperty(_player, 'ao', 'null');
    await setMpvProperty(_player, 'audio-fallback-to-null', 'yes');
    await setBuffer(_player, buffer);
    // A short network drop: reconnect instead of ending the stream. Also
    // after a long pause: with the buffer full nothing is read, and a proxy
    // in front of the server closes a connection that sits idle.
    await setMpvProperty(_player, 'network-timeout', '20');
    await setMpvProperty(
      _player,
      'stream-lavf-o',
      'reconnect=1,reconnect_streamed=1,reconnect_delay_max=5',
    );
    await _player.open(
      Media(url.toString(), httpHeaders: headers, start: start),
    );
    // Track changes only work once the file is loaded (its length known).
    try {
      await _player.stream.duration
          .firstWhere((d) => d > Duration.zero)
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      // Slow server or a live stream: carry on, the screen shows buffering.
    }
    // In a browser media_kit starts there itself: a "#t=" on a file's
    // URL, hls.js's startPosition for a transcode (third_party/README.md).
    // Not a seek after: hls.js would ask the server for segments out of
    // order, and its transcode would restart.
    if (onWeb) await _browserPlaying();
  }

  /// Until the browser really plays (the position moves on), for a few
  /// seconds at most. When this stream replaces another, the browser drops
  /// the play() sent with the new source (hls.js reattaching cuts it
  /// short), sometimes only after it seemed to start: it would sit paused.
  /// Opening plays, as mpv does.
  Future<void> _browserPlaying() async {
    for (var i = 0; i < 20; i++) {
      if (!_player.state.playing) await _player.play();
      final before = _player.state.position;
      await Future<void>.delayed(const Duration(milliseconds: 150));
      if (_player.state.playing && _player.state.position > before) return;
    }
  }

  /// How to decode. On Android by name: the decoder drawing straight to
  /// the GPU, else copying its frames, which works without that interop.
  Future<String> _hwdec() async {
    if (!options.hardwareDecoding) return 'no';
    if (!onAndroid) return 'auto-safe';
    // media_kit's choice on an emulator, whose decoders break.
    if (await mpvPropertyOf(_player, 'hwdec') == 'no') return 'no';
    return 'mediacodec,mediacodec-copy';
  }

  @override
  EngineTrack get audioTrack {
    final current = _player.state.track.audio;
    final known = _player.state.tracks.audio.where((t) => t.id == current.id);
    final t = known.isEmpty ? current : known.first;
    return (id: current.id, language: t.language, title: t.title);
  }

  @override
  EngineTrack get subtitleTrack {
    final current = _player.state.track.subtitle;
    final known = _player.state.tracks.subtitle.where(
      (t) => t.id == current.id,
    );
    final t = known.isEmpty ? current : known.first;
    return (id: current.id, language: t.language, title: t.title);
  }

  @override
  Future<void> selectAudioTrack(String mpvId) => _player.setAudioTrack(
    mpvId == 'no' ? AudioTrack.no() : AudioTrack(mpvId, null, null),
  );

  @override
  Future<void> selectSubtitleTrack(String mpvId) => _player.setSubtitleTrack(
    mpvId == 'no' ? SubtitleTrack.no() : SubtitleTrack(mpvId, null, null),
  );

  @override
  Future<void> addSubtitle(Uri url, {String? title, String? language}) =>
      _player.setSubtitleTrack(
        SubtitleTrack.uri(url.toString(), title: title, language: language),
      );

  @override
  double get volume => _player.state.volume;

  @override
  Stream<double> get volumeStream => _player.stream.volume;

  @override
  Future<void> setVolume(double volume) =>
      _player.setVolume(volume.clamp(0, 100).toDouble());

  bool _muted = false;
  double _unmutedVolume = 100;
  final _mutedController = StreamController<bool>.broadcast();

  @override
  bool get muted => _muted;

  @override
  Stream<bool> get mutedStream => _mutedController.stream;

  @override
  Future<void> setMuted(bool muted) async {
    if (onWeb) {
      // No mpv "mute": the sound is turned down, and back up after.
      if (muted && !_muted) _unmutedVolume = _player.state.volume;
      await _player.setVolume(muted ? 0 : _unmutedVolume);
    } else {
      await setMpvProperty(_player, 'mute', muted ? 'yes' : 'no');
    }
    _muted = muted;
    _mutedController.add(muted);
  }

  /// An mpv property as text, e.g. `current-tracks/audio/lang` or
  /// `sub-text`. For tests that check what mpv really does.
  Future<String> mpvProperty(String name) => mpvPropertyOf(_player, name);

  /// mpv's view of smoothness: is decoding on the GPU, at which rates,
  /// how many frames were dropped or shown late, and how the stream loads
  /// (bytes per second, seconds ahead).
  static const diagnosticProperties = [
    'hwdec-current',
    'hwdec-interop',
    'video-codec',
    'video-params/pixelformat',
    'video-params/w',
    'video-params/h',
    'container-fps',
    'estimated-vf-fps',
    'display-fps',
    'video-sync',
    'frame-drop-count',
    'decoder-frame-drop-count',
    'mistimed-frame-count',
    'vo-delayed-frame-count',
    'current-vo',
    'cache-speed',
    'demuxer-cache-duration',
  ];

  @override
  Future<Map<String, String>> diagnostics() async => {
    for (final name in diagnosticProperties)
      name: await mpvPropertyOf(_player, name).catchError((_) => '?'),
  };

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> playOrPause() => _player.playOrPause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Duration get position => _player.state.position;

  @override
  Duration get duration => _player.state.duration;

  @override
  bool get playing => _player.state.playing;

  @override
  Stream<Duration> get positionStream => _player.stream.position;

  @override
  Stream<Duration> get durationStream => _player.stream.duration;

  @override
  Stream<bool> get playingStream => _player.stream.playing;

  @override
  Stream<bool> get bufferingStream => _player.stream.buffering;

  @override
  Duration get buffer => _player.state.buffer;

  @override
  Stream<Duration> get bufferStream => _player.stream.buffer;

  @override
  Stream<NetworkSample> get networkSamples => networkSamplesOf(_player);

  @override
  double get rate => _player.state.rate;

  @override
  Stream<double> get rateStream => _player.stream.rate;

  @override
  Future<void> setRate(double rate) => _player.setRate(rate);

  @override
  Stream<void> get completedStream => _completed;

  @override
  Stream<String> get errorStream => _player.stream.error;

  final _videoKey = GlobalKey<VideoState>();

  /// The last lift asked for: the video may not be built yet when the
  /// player opens with its controls showing, and starts with it then.
  double _lift = 0;

  /// Subtitles: 24 px off the bottom, plus the lift.
  static EdgeInsets _subtitlePadding(double lift) =>
      EdgeInsets.fromLTRB(16, 0, 16, 24 + lift);

  @override
  Widget buildVideo() => switch (_video) {
    null => const SizedBox.shrink(),
    final video => _ScreenSizedVideo(
      controller: video,
      // Also pauses when the app goes to the background.
      child: Video(
        key: _videoKey,
        controller: video,
        controls: null,
        fill: Colors.black,
        subtitleViewConfiguration: SubtitleViewConfiguration(
          padding: _subtitlePadding(_lift),
        ),
      ),
    ),
  };

  @override
  void setSubtitleLift(double pixels) {
    _lift = pixels;
    _videoKey.currentState?.setSubtitleViewPadding(
      _subtitlePadding(pixels),
      duration: const Duration(milliseconds: 200),
    );
  }

  @override
  Future<void> dispose() async {
    await _mpvLog.cancel();
    await _mutedController.close();
    await _player.dispose();
  }
}

/// Has mpv draw the picture at the size it takes on screen, in physical
/// pixels, as jellyfin-desktop does. Left alone, media_kit draws it at the
/// video's own size and Flutter stretches that texture with a bilinear
/// filter and no mipmaps: shrinking (4K on a 1080p screen, a small window)
/// came out jagged, and mpv's own scalers never ran. mpv letterboxes inside
/// the area itself.
///
/// Not on Android: media_kit has no size to set there (the decoder draws
/// straight to its surface).
class _ScreenSizedVideo extends StatefulWidget {
  const _ScreenSizedVideo({required this.controller, required this.child});

  final VideoController controller;
  final Widget child;

  @override
  State<_ScreenSizedVideo> createState() => _ScreenSizedVideoState();
}

class _ScreenSizedVideoState extends State<_ScreenSizedVideo> {
  /// Each new size reallocates the texture: while the window is being
  /// dragged, only once it rests.
  static const _settle = Duration(milliseconds: 150);

  Timer? _timer;
  (int, int)? _sent;

  void _resize(Size logical, double ratio) {
    if (!logical.isFinite || logical.isEmpty) return;
    final size = (
      (logical.width * ratio).round(),
      (logical.height * ratio).round(),
    );
    if (size == _sent) return;
    _timer?.cancel();
    void send() {
      _sent = size;
      unawaited(widget.controller.setSize(width: size.$1, height: size.$2));
    }

    // The first size at once: no frame at the video's size first.
    if (_sent == null) return send();
    _timer = Timer(_settle, send);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // A browser scales its <video> by itself (no setSize there).
    if (onAndroid || onWeb) return widget.child;
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        _resize(constraints.biggest, ratio);
        return widget.child;
      },
    );
  }
}
