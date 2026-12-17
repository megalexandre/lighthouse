// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_configuration.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_UserConfiguration _$UserConfigurationFromJson(Map<String, dynamic> json) =>
    _UserConfiguration(
      audioLanguagePreference: json['AudioLanguagePreference'] as String?,
      subtitleLanguagePreference: json['SubtitleLanguagePreference'] as String?,
      subtitleMode:
          $enumDecodeNullable(
            _$SubtitlePlaybackModeEnumMap,
            json['SubtitleMode'],
            unknownValue: SubtitlePlaybackMode.defaultMode,
          ) ??
          SubtitlePlaybackMode.defaultMode,
      playDefaultAudioTrack: json['PlayDefaultAudioTrack'] as bool? ?? true,
      enableNextEpisodeAutoPlay:
          json['EnableNextEpisodeAutoPlay'] as bool? ?? true,
      latestItemsExcludes:
          (json['LatestItemsExcludes'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const <String>[],
    );

const _$UserConfigurationFieldMap = <String, String>{
  'audioLanguagePreference': 'AudioLanguagePreference',
  'subtitleLanguagePreference': 'SubtitleLanguagePreference',
  'subtitleMode': 'SubtitleMode',
  'playDefaultAudioTrack': 'PlayDefaultAudioTrack',
  'enableNextEpisodeAutoPlay': 'EnableNextEpisodeAutoPlay',
  'latestItemsExcludes': 'LatestItemsExcludes',
};

Map<String, dynamic> _$UserConfigurationToJson(_UserConfiguration instance) =>
    <String, dynamic>{
      'AudioLanguagePreference': ?instance.audioLanguagePreference,
      'SubtitleLanguagePreference': ?instance.subtitleLanguagePreference,
      'SubtitleMode': _$SubtitlePlaybackModeEnumMap[instance.subtitleMode]!,
      'PlayDefaultAudioTrack': instance.playDefaultAudioTrack,
      'EnableNextEpisodeAutoPlay': instance.enableNextEpisodeAutoPlay,
      'LatestItemsExcludes': instance.latestItemsExcludes,
    };

const _$SubtitlePlaybackModeEnumMap = {
  SubtitlePlaybackMode.defaultMode: 'Default',
  SubtitlePlaybackMode.always: 'Always',
  SubtitlePlaybackMode.onlyForced: 'OnlyForced',
  SubtitlePlaybackMode.none: 'None',
  SubtitlePlaybackMode.smart: 'Smart',
};
