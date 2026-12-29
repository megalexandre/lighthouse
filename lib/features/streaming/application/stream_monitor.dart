import '../domain/stream_health.dart';

/// Tells how a playing stream holds up, from one look a second. Only from
/// what the player shows, so it works in a browser too.
class StreamMonitor {
  /// The seconds it judges by. A converted video comes in pieces of 3 to
  /// 6 s: over less, a good stream looks like it stops and goes.
  static const _over = 10;

  /// A pause this long, in seconds: the network may have changed since.
  static const _longPause = 60;

  final _looks = <StreamLook>[];
  bool _moving = false;
  int _paused = 0;

  /// Whether the last look was the first after a long pause.
  bool get backFromPause => _backFromPause;
  bool _backFromPause = false;

  /// Null until it has seen enough of the stream without a break: just
  /// opened, after a seek or a pause, and when it is loaded to its end.
  StreamHealth? add(StreamLook look) {
    _backFromPause = look.playing && _paused >= _longPause;
    _paused = look.playing ? 0 : _paused + 1;

    final last = _looks.lastOrNull;
    final loading =
        look.playing &&
        !look.complete &&
        // Behind by a moment it ran dry; by more, this stream or this place
        // in it is yet to load.
        look.loadedTo > look.position - const Duration(seconds: 1);
    if (!loading || (last != null && _jumped(last, look))) reset();
    if (!loading) return null;
    // Until it moves it waits for its first data, or the server's converter
    // to start: no matter of speed.
    if (!_moving) {
      _moving = _looks.isNotEmpty && look.position > _looks.last.position;
      _looks.clear();
    }
    _looks.add(look);
    if (_looks.length <= _over) return null;
    if (_looks.length > _over + 1) _looks.removeAt(0);
    final loaded = look.loadedTo - _looks.first.loadedTo;
    return StreamHealth(
      ahead: look.ahead,
      loading: loaded.inMilliseconds / 1000 / _over,
      rate: look.rate,
    );
  }

  /// Starts over.
  void reset() {
    _looks.clear();
    _moving = false;
  }

  /// A seek, another stream, another speed: what came before says nothing
  /// of what comes. A look can come late, so a second or two more is none.
  static bool _jumped(StreamLook a, StreamLook b) {
    final moved = b.position - a.position;
    return moved < Duration.zero ||
        moved >
            const Duration(seconds: 1) * b.rate + const Duration(seconds: 2) ||
        b.loadedTo < a.loadedTo ||
        b.rate != a.rate;
  }
}
