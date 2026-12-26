import 'package:media_kit/media_kit.dart';

import '../../streaming/domain/buffer_plan.dart';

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
