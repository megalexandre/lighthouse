// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'base_item_person.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_BaseItemPerson _$BaseItemPersonFromJson(Map<String, dynamic> json) =>
    _BaseItemPerson(
      id: json['Id'] as String,
      name: json['Name'] as String,
      role: json['Role'] as String?,
      type: json['Type'] as String?,
      primaryImageTag: json['PrimaryImageTag'] as String?,
    );

const _$BaseItemPersonFieldMap = <String, String>{
  'id': 'Id',
  'name': 'Name',
  'role': 'Role',
  'type': 'Type',
  'primaryImageTag': 'PrimaryImageTag',
};

Map<String, dynamic> _$BaseItemPersonToJson(_BaseItemPerson instance) =>
    <String, dynamic>{
      'Id': instance.id,
      'Name': instance.name,
      'Role': ?instance.role,
      'Type': ?instance.type,
      'PrimaryImageTag': ?instance.primaryImageTag,
    };

_NameGuidPair _$NameGuidPairFromJson(Map<String, dynamic> json) =>
    _NameGuidPair(name: json['Name'] as String, id: json['Id'] as String?);

const _$NameGuidPairFieldMap = <String, String>{'name': 'Name', 'id': 'Id'};

Map<String, dynamic> _$NameGuidPairToJson(_NameGuidPair instance) =>
    <String, dynamic>{'Name': instance.name, 'Id': ?instance.id};
