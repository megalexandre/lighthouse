import 'package:media_kit/media_kit.dart';

import '../../streaming/domain/buffer_plan.dart';

/// No mpv in a browser: nothing to set.
Future<void> setMpvProperty(Player player, String name, String value) async {}

/// No mpv in a browser: every property reads as unknown.
Future<String> mpvPropertyOf(Player player, String name) async => '?';

/// Has [player] load the next media as [plan] says, when hls.js plays it (a
/// transcode). A file in a `<video>` is the browser's to load, and hls.js
/// cannot wait before it starts ([BufferPlan.startAfter]).
Future<void> setBuffer(Player player, BufferPlan plan) async {
  (player.platform! as WebPlayer).hlsBuffer = (
    bytes: plan.budget.aheadBytes,
    seconds: plan.ahead.inSeconds,
  );
}
