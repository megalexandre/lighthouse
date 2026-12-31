// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_policy.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_UserPolicy _$UserPolicyFromJson(Map<String, dynamic> json) => _UserPolicy(
  enableVideoPlaybackTranscoding:
      json['EnableVideoPlaybackTranscoding'] as bool? ?? true,
  enableContentDownloading: json['EnableContentDownloading'] as bool? ?? true,
);

const _$UserPolicyFieldMap = <String, String>{
  'enableVideoPlaybackTranscoding': 'EnableVideoPlaybackTranscoding',
  'enableContentDownloading': 'EnableContentDownloading',
};

Map<String, dynamic> _$UserPolicyToJson(_UserPolicy instance) =>
    <String, dynamic>{
      'EnableVideoPlaybackTranscoding': instance.enableVideoPlaybackTranscoding,
      'EnableContentDownloading': instance.enableContentDownloading,
    };
