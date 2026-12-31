// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'server_configuration.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ServerConfiguration _$ServerConfigurationFromJson(Map<String, dynamic> json) =>
    _ServerConfiguration(
      minResumePct: (json['MinResumePct'] as num?)?.toInt() ?? 5,
      maxResumePct: (json['MaxResumePct'] as num?)?.toInt() ?? 90,
      minResumeDurationSeconds:
          (json['MinResumeDurationSeconds'] as num?)?.toInt() ?? 300,
    );

const _$ServerConfigurationFieldMap = <String, String>{
  'minResumePct': 'MinResumePct',
  'maxResumePct': 'MaxResumePct',
  'minResumeDurationSeconds': 'MinResumeDurationSeconds',
};

Map<String, dynamic> _$ServerConfigurationToJson(
  _ServerConfiguration instance,
) => <String, dynamic>{
  'MinResumePct': instance.minResumePct,
  'MaxResumePct': instance.maxResumePct,
  'MinResumeDurationSeconds': instance.minResumeDurationSeconds,
};
