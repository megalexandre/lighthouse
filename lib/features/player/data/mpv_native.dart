import 'dart:convert';

import 'package:media_kit/media_kit.dart';

import '../../streaming/domain/bitrate.dart';
import '../../streaming/domain/buffer_plan.dart';
import '../../streaming/domain/network_sample.dart';

/// Sets one of mpv's properties on [player].
Future<void> setMpvProperty(Player player, String name, String value) =>
    (player.platform! as NativePlayer).setProperty(name, value);

/// One of mpv's properties on [player], as text.
Future<String> mpvPropertyOf(Player player, String name) =>
    (player.platform! as NativePlayer).getProperty(name);

/// Has [player] load the next media as [plan] says.
Future<void> setBuffer(Player player, BufferPlan plan) async {
  final wait = plan.startAfter > Duration.zero;
  final properties = {
    // media_kit turns the disk cache on. With it mpv's byte limits count
    // only the packets' metadata: the whole film went to ~/.cache/mpv as
    // fast as the network gave it.
    'cache-on-disk': 'no',
    'cache-secs': '${plan.ahead.inSeconds}',
    'demuxer-max-bytes': '${plan.budget.aheadBytes}',
    'demuxer-max-back-bytes': '${plan.budget.behindBytes}',
    'cache-pause-initial': wait ? 'yes' : 'no',
    // Also how much to load after running dry: 1 s is mpv's default.
    'cache-pause-wait': wait ? '${plan.startAfter.inSeconds}' : '1',
  };
  for (final MapEntry(:key, :value) in properties.entries) {
    await setMpvProperty(player, key, value);
  }
}

/// How [player]'s stream loads, once a second.
Stream<NetworkSample> networkSamplesOf(Player player) =>
    Stream<void>.periodic(const Duration(seconds: 1))
        .asyncMap((_) async {
          try {
            return networkSample(
              await mpvPropertyOf(player, 'demuxer-cache-state'),
            );
          } on AssertionError {
            // media_kit's way to say the player was let go meanwhile.
            return null;
          }
        })
        .where((sample) => sample != null)
        .cast();

/// What mpv's `demuxer-cache-state` (JSON) says of the stream; null when
/// nothing is loading.
NetworkSample? networkSample(String cacheState) {
  if (cacheState.isEmpty) return null;
  return switch (jsonDecode(cacheState)) {
    {
          'raw-input-rate': final num bytesPerSecond,
          'fw-bytes': final num aheadBytes,
        } &&
        final Map<String, dynamic> state =>
      NetworkSample(
        speed: Bitrate.bytes(bytesPerSecond.toInt()),
        // Missing until there is a packet.
        ahead: Duration(
          milliseconds: ((state['cache-duration'] as num? ?? 0) * 1000).toInt(),
        ),
        aheadBytes: aheadBytes.toInt(),
        complete: state['eof'] == true,
      ),
    _ => null,
  };
}
