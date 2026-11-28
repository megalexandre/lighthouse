import 'package:media_kit/media_kit.dart';

/// Sets one of mpv's properties on [player].
Future<void> setMpvProperty(Player player, String name, String value) =>
    (player.platform! as NativePlayer).setProperty(name, value);

/// One of mpv's properties on [player], as text.
Future<String> mpvPropertyOf(Player player, String name) =>
    (player.platform! as NativePlayer).getProperty(name);
