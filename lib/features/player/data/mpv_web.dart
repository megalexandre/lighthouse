import 'package:media_kit/media_kit.dart';

/// No mpv in a browser: nothing to set.
Future<void> setMpvProperty(Player player, String name, String value) async {}

/// No mpv in a browser: every property reads as unknown.
Future<String> mpvPropertyOf(Player player, String name) async => '?';
