import '../../../api/models/device_profile.dart';

/// What the app can play, as told to the server. mpv plays nearly every
/// container and codec, so everything is direct play; the server only
/// transcodes when it has to (e.g. a bitrate limit), to HLS. Ported from
/// getDeviceProfile() in jellyfin-desktop/native/nativeshell.js, without
/// its optional "force transcode" settings (they come with F4 settings).
/// [maxStreamingBitrate] (bits/s) is the quality setting; above it the
/// server transcodes down.
DeviceProfile appDeviceProfile({int? maxStreamingBitrate}) => DeviceProfile(
  name: 'Lighthouse',
  maxStaticBitrate: 1000000000,
  maxStreamingBitrate: maxStreamingBitrate ?? 1000000000,
  musicStreamingTranscodingBitrate: 1280000,
  directPlayProfiles: const [
    DirectPlayProfile(type: 'Video'),
    DirectPlayProfile(type: 'Audio'),
  ],
  transcodingProfiles: const [
    TranscodingProfile(
      type: 'Audio',
      container: 'mp3',
      protocol: 'http',
      audioCodec: 'mp3',
    ),
    TranscodingProfile(
      type: 'Video',
      container: 'ts',
      protocol: 'hls',
      videoCodec: 'h264,h265,hevc,mpeg4,mpeg2video',
      audioCodec: 'aac,mp3,ac3,opus,vorbis',
      maxAudioChannels: '6',
    ),
  ],
  subtitleProfiles: [
    for (final format in [
      'srt',
      'subrip',
      'ass',
      'ssa',
      'sub',
      'smi',
      'vtt',
      'webvtt',
    ]) ...[
      SubtitleProfile(format: format, method: 'External'),
      SubtitleProfile(format: format, method: 'Embed'),
    ],
    for (final format in ['pgssub', 'pgs', 'dvdsub', 'dvbsub'])
      SubtitleProfile(format: format, method: 'Embed'),
  ],
);

/// What a browser's `<video>` plays, as told to the server: only that is
/// direct play; anything else is transcoded to HLS with H.264 and AAC,
/// which hls.js (bundled with media_kit) plays in every browser, turning
/// the server's TS segments into what Media Source Extensions take.
/// From jellyfin-web's browserDeviceProfile.js, cut to what every current
/// browser has (HEVC, AC-3 and DTS are not everywhere: transcoded).
///
/// Subtitles: text ones as WebVTT files beside the video (the server
/// converts SRT, ASS...; the browser reads only VTT); pictures (PGS,
/// VobSub) burned into the video, as the browser cannot draw them.
DeviceProfile browserDeviceProfile({int? maxStreamingBitrate}) => DeviceProfile(
  name: 'Lighthouse (web)',
  maxStaticBitrate: 1000000000,
  maxStreamingBitrate: maxStreamingBitrate ?? 1000000000,
  musicStreamingTranscodingBitrate: 384000,
  directPlayProfiles: const [
    DirectPlayProfile(
      type: 'Video',
      container: 'mp4,m4v',
      videoCodec: 'h264,vp9,av1',
      audioCodec: 'aac,mp3,opus,flac',
    ),
    DirectPlayProfile(
      type: 'Video',
      container: 'webm',
      videoCodec: 'vp8,vp9,av1',
      audioCodec: 'vorbis,opus',
    ),
    DirectPlayProfile(type: 'Audio', container: 'mp3', audioCodec: 'mp3'),
    DirectPlayProfile(
      type: 'Audio',
      container: 'm4a,m4b,mp4',
      audioCodec: 'aac',
    ),
    DirectPlayProfile(type: 'Audio', container: 'flac', audioCodec: 'flac'),
    DirectPlayProfile(
      type: 'Audio',
      container: 'ogg,oga,webm',
      audioCodec: 'vorbis,opus',
    ),
    DirectPlayProfile(type: 'Audio', container: 'wav'),
  ],
  transcodingProfiles: const [
    TranscodingProfile(
      type: 'Audio',
      container: 'mp3',
      protocol: 'http',
      audioCodec: 'mp3',
    ),
    TranscodingProfile(
      type: 'Video',
      container: 'ts',
      protocol: 'hls',
      videoCodec: 'h264',
      audioCodec: 'aac,mp3',
      maxAudioChannels: '2',
    ),
  ],
  subtitleProfiles: [
    for (final format in ['vtt', 'webvtt'])
      SubtitleProfile(format: format, method: 'External'),
    for (final format in ['pgssub', 'pgs', 'dvdsub', 'dvbsub'])
      SubtitleProfile(format: format, method: 'Encode'),
  ],
);
