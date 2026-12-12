import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../../core/browser.dart';
import '../../../core/log.dart';
import '../../../core/platform.dart';
import '../../../core/storage.dart';
import '../../../core/tizen.dart';

/// The microphone could not record: no permission, or nothing to record
/// with (on Linux, no `parecord`: PulseAudio or PipeWire's pulse layer).
class RecordingFailed implements Exception {
  const RecordingFailed(this.reason);

  final String reason;

  @override
  String toString() => 'RecordingFailed: $reason';
}

/// Records voice notes, each kept under a name of its own (a file in
/// [voiceNotesDirectoryProvider]; in a browser, an entry in its
/// IndexedDB).
abstract interface class NoteRecorder {
  /// Starts recording a new note; returns its name. Throws
  /// [RecordingFailed].
  Future<String> start();

  /// Ends the recording, the note kept; how long it is.
  Future<Duration> stop();

  /// Ends the recording and drops it.
  Future<void> cancel();
}

/// Plays one voice note at a time.
abstract interface class NotePlayer {
  /// The name of the note playing; null when none.
  ValueListenable<String?> get playing;

  /// Plays the note [name], stopping whatever played.
  Future<void> play(String name);

  Future<void> stop();
}

/// Where voice notes are kept: beside the reader's other files, on this
/// device only. Not in a browser (no files): there, [_browserNotes].
final voiceNotesDirectoryProvider = FutureProvider<Directory>(
  (_) async => Directory(
    '${(await getApplicationSupportDirectory()).path}/reader/voice-notes',
  ),
);

final _browserNotes = Provider<BlobStore>((_) => browserBlobs('voice-notes'));

final noteRecorderProvider = Provider<NoteRecorder>((ref) {
  if (onWeb) return BrowserNoteRecorder(ref.read(_browserNotes));
  final recorder = MicNoteRecorder(
    () => ref.read(voiceNotesDirectoryProvider.future),
  );
  ref.onDispose(() => unawaited(recorder.dispose()));
  return recorder;
});

final notePlayerProvider = Provider<NotePlayer>((ref) {
  final player = MpvNotePlayer(
    onWeb
        ? BrowserNoteSource(ref.read(_browserNotes))
        : FileNoteSource(() => ref.read(voiceNotesDirectoryProvider.future)),
  );
  ref.onDispose(() => unawaited(player.dispose()));
  return player;
});

/// Deletes the voice note [name] (its highlight gone, or the note alone).
final voiceNoteRemoverProvider = Provider<Future<void> Function(String name)>(
  (ref) => (name) async {
    if (onWeb) return ref.read(_browserNotes).delete(name);
    final dir = await ref.read(voiceNotesDirectoryProvider.future);
    final file = File('${dir.path}/$name');
    // Small: done at once (and widget tests' fake clock never finishes
    // real asynchronous file work).
    if (file.existsSync()) file.deleteSync();
  },
);

/// Whether there is a microphone to record voice notes with. Read once
/// before the app starts ([hasMicrophone]); without one the reader does not
/// offer to record (the notes already made still play).
final microphoneProvider = Provider<bool>((_) => true);

/// Asks Android whether the device has a microphone (most TVs have none).
/// A Samsung TV gives its apps none (its remote's voice is the TV's own).
/// Elsewhere there is taken to be one: the recorder says when it cannot.
Future<bool> hasMicrophone() async {
  if (onTizen) return false;
  if (!onAndroid) return true;
  try {
    return await const MethodChannel('lighthouse/device')
            .invokeMethod<bool>('microphone') ??
        true;
  } on PlatformException catch (e) {
    log.warning('device', 'microphone failed', e.message);
    return true;
  }
}

/// The microphone, through the record package. Android records AAC (an
/// .m4a, small). Linux takes the raw sound from `parecord` and writes a
/// WAV itself: the package's file mode there needs ffmpeg installed, which
/// a desktop may not have.
class MicNoteRecorder implements NoteRecorder {
  MicNoteRecorder(this._directory);

  final Future<Directory> Function() _directory;
  AudioRecorder? _recorder;
  AudioRecorder get _mic => _recorder ??= AudioRecorder();

  /// Mono, at a rate made for speech: a minute is under 2 MB as WAV.
  static const _sampleRate = 16000;

  File? _file;
  final _clock = Stopwatch();
  BytesBuilder? _pcm;
  Completer<void>? _streamDone;

  bool get _raw => onLinux;

  @override
  Future<String> start() async {
    if (!await _mic.hasPermission()) {
      throw const RecordingFailed('no permission to use the microphone');
    }
    final dir = await _directory();
    await dir.create(recursive: true);
    final name =
        '${DateTime.now().millisecondsSinceEpoch}.${_raw ? 'wav' : 'm4a'}';
    final file = File('${dir.path}/$name');
    try {
      if (_raw) {
        final pcm = BytesBuilder(copy: false);
        final done = Completer<void>();
        final stream = await _mic.startStream(
          const RecordConfig(
            encoder: AudioEncoder.pcm16bits,
            sampleRate: _sampleRate,
            numChannels: 1,
          ),
        );
        stream.listen(
          pcm.add,
          onDone: done.complete,
          onError: (Object e) {
            if (!done.isCompleted) done.complete();
          },
        );
        _pcm = pcm;
        _streamDone = done;
      } else {
        await _mic.start(
          const RecordConfig(numChannels: 1, sampleRate: 44100),
          path: file.path,
        );
      }
    } on Object catch (e) {
      log.warning('reader', 'could not record', e);
      throw RecordingFailed('$e');
    }
    _file = file;
    _clock
      ..reset()
      ..start();
    return name;
  }

  @override
  Future<Duration> stop() async {
    _clock.stop();
    final file = _file;
    _file = null;
    await _mic.stop();
    if (_raw && file != null) {
      // The stream ends once parecord is gone.
      await _streamDone?.future.timeout(
        const Duration(seconds: 2),
        onTimeout: () {},
      );
      final pcm = _pcm?.takeBytes() ?? Uint8List(0);
      _pcm = null;
      await file.writeAsBytes(wavFile(pcm, sampleRate: _sampleRate));
      return pcmLength(pcm.length, sampleRate: _sampleRate);
    }
    return _clock.elapsed;
  }

  @override
  Future<void> cancel() async {
    _clock.stop();
    final file = _file;
    _file = null;
    _pcm = null;
    await _mic.cancel();
    if (file != null && file.existsSync()) await file.delete();
  }

  Future<void> dispose() async => _recorder?.dispose();
}

/// How long [bytes] of 16-bit mono PCM at [sampleRate] play.
Duration pcmLength(int bytes, {required int sampleRate}) =>
    Duration(microseconds: bytes ~/ 2 * 1000000 ~/ sampleRate);

/// [pcm] (16-bit little-endian samples, [channels] interleaved) as a WAV
/// file.
Uint8List wavFile(Uint8List pcm, {required int sampleRate, int channels = 1}) {
  const bits = 16;
  final header = ByteData(44);
  void ascii(int at, String text) {
    for (var i = 0; i < text.length; i++) {
      header.setUint8(at + i, text.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  header.setUint32(4, 36 + pcm.length, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  header
    ..setUint32(16, 16, Endian.little) // Size of this chunk.
    ..setUint16(20, 1, Endian.little) // PCM.
    ..setUint16(22, channels, Endian.little)
    ..setUint32(24, sampleRate, Endian.little)
    ..setUint32(28, sampleRate * channels * bits ~/ 8, Endian.little)
    ..setUint16(32, channels * bits ~/ 8, Endian.little)
    ..setUint16(34, bits, Endian.little);
  ascii(36, 'data');
  header.setUint32(40, pcm.length, Endian.little);
  return (BytesBuilder(copy: false)
        ..add(header.buffer.asUint8List())
        ..add(pcm))
      .takeBytes();
}

/// In a browser: the record package's own recording (MediaRecorder),
/// Opus in WebM where the browser has it (Chrome, Firefox), else AAC in MP4
/// (Safari), kept in [_notes] (IndexedDB) once saved.
class BrowserNoteRecorder implements NoteRecorder {
  BrowserNoteRecorder(this._notes);

  final BlobStore _notes;
  AudioRecorder? _recorder;
  AudioRecorder get _mic => _recorder ??= AudioRecorder();
  String? _name;
  final _clock = Stopwatch();

  @override
  Future<String> start() async {
    // Asks the user (the browser's prompt) the first time.
    if (!await _mic.hasPermission()) {
      throw const RecordingFailed('no permission to use the microphone');
    }
    final (
      encoder,
      extension,
    ) = await _mic.isEncoderSupported(AudioEncoder.opus)
        ? (AudioEncoder.opus, 'webm')
        : (AudioEncoder.aacLc, 'm4a');
    final name = '${DateTime.now().millisecondsSinceEpoch}.$extension';
    try {
      // The path is not used in a browser: the recording is a blob.
      await _mic.start(
        RecordConfig(encoder: encoder, numChannels: 1),
        path: '',
      );
    } on Object catch (e) {
      log.warning('reader', 'could not record', e);
      throw RecordingFailed('$e');
    }
    _name = name;
    _clock
      ..reset()
      ..start();
    return name;
  }

  @override
  Future<Duration> stop() async {
    _clock.stop();
    final name = _name;
    _name = null;
    final url = await _mic.stop();
    if (name != null && url != null) {
      try {
        await _notes.write(name, await browserFetchBytes(url));
      } on Object catch (e) {
        log.warning('reader', 'voice note not kept', e);
      } finally {
        browserRevokeUrl(url);
      }
    }
    return _clock.elapsed;
  }

  @override
  Future<void> cancel() async {
    _clock.stop();
    _name = null;
    await _mic.cancel();
  }
}

/// Where [MpvNotePlayer] finds a note to play.
abstract interface class NoteSource {
  /// What media_kit opens for [name]; null when there is no such note.
  Future<String?> open(String name);

  /// [open]'s result is no longer needed.
  void close(String opened);
}

/// The notes' folder.
class FileNoteSource implements NoteSource {
  FileNoteSource(this._directory);

  final Future<Directory> Function() _directory;

  @override
  Future<String?> open(String name) async =>
      '${(await _directory()).path}/$name';

  @override
  void close(String opened) {}
}

/// The browser's IndexedDB: the note's bytes, as a blob URL the <audio>
/// plays.
class BrowserNoteSource implements NoteSource {
  BrowserNoteSource(this._notes);

  final BlobStore _notes;

  @override
  Future<String?> open(String name) async {
    final bytes = await _notes.read(name);
    if (bytes == null) return null;
    return browserObjectUrl(
      bytes,
      name.endsWith('.m4a') ? 'audio/mp4' : 'audio/webm',
    );
  }

  @override
  void close(String opened) => browserRevokeUrl(opened);
}

/// Plays voice notes with mpv (media_kit), as the app plays everything (in
/// a browser, its <audio>). Its own player, made on the first note played:
/// it does not touch the video or music playing.
class MpvNotePlayer implements NotePlayer {
  MpvNotePlayer(this._source);

  final NoteSource _source;
  Player? _player;
  final _playing = ValueNotifier<String?>(null);
  StreamSubscription<bool>? _completed;
  String? _opened;

  @override
  ValueListenable<String?> get playing => _playing;

  Player get _mpv {
    final player = _player;
    if (player != null) return player;
    final made = Player(
      configuration: const PlayerConfiguration(title: 'Lighthouse'),
    );
    _completed = made.stream.completed.listen((done) {
      if (done) _playing.value = null;
    });
    return _player = made;
  }

  @override
  Future<void> play(String name) async {
    _playing.value = name;
    _release();
    try {
      final opened = _opened = await _source.open(name);
      if (opened == null) throw StateError('no voice note $name');
      await _mpv.open(Media(opened));
    } on Object catch (e) {
      log.warning('reader', 'could not play a voice note', e);
      _playing.value = null;
    }
  }

  void _release() {
    final opened = _opened;
    _opened = null;
    if (opened != null) _source.close(opened);
  }

  @override
  Future<void> stop() async {
    _playing.value = null;
    await _player?.stop();
    _release();
  }

  Future<void> dispose() async {
    await _completed?.cancel();
    await _player?.dispose();
    _release();
    _playing.dispose();
  }
}
