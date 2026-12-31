// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'base_item_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_BaseItemDto _$BaseItemDtoFromJson(Map<String, dynamic> json) => _BaseItemDto(
  id: json['Id'] as String,
  name: json['Name'] as String,
  type: $enumDecode(
    _$BaseItemKindEnumMap,
    json['Type'],
    unknownValue: BaseItemKind.unknown,
  ),
  collectionType: json['CollectionType'] as String?,
  overview: json['Overview'] as String?,
  productionYear: (json['ProductionYear'] as num?)?.toInt(),
  officialRating: json['OfficialRating'] as String?,
  runTimeTicks: (json['RunTimeTicks'] as num?)?.toInt(),
  indexNumber: (json['IndexNumber'] as num?)?.toInt(),
  parentIndexNumber: (json['ParentIndexNumber'] as num?)?.toInt(),
  seriesId: json['SeriesId'] as String?,
  seriesName: json['SeriesName'] as String?,
  seasonId: json['SeasonId'] as String?,
  seasonName: json['SeasonName'] as String?,
  seriesPrimaryImageTag: json['SeriesPrimaryImageTag'] as String?,
  albumArtist: json['AlbumArtist'] as String?,
  albumId: json['AlbumId'] as String?,
  album: json['Album'] as String?,
  albumPrimaryImageTag: json['AlbumPrimaryImageTag'] as String?,
  imageTags:
      (json['ImageTags'] as Map<String, dynamic>?)?.map(
        (k, e) => MapEntry(k, e as String),
      ) ??
      const {},
  backdropImageTags:
      (json['BackdropImageTags'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
  userData: json['UserData'] == null
      ? null
      : UserItemDataDto.fromJson(json['UserData'] as Map<String, dynamic>),
  childCount: (json['ChildCount'] as num?)?.toInt(),
  mediaStreams:
      (json['MediaStreams'] as List<dynamic>?)
          ?.map((e) => MediaStream.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  mediaSources:
      (json['MediaSources'] as List<dynamic>?)
          ?.map((e) => MediaSourceInfo.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  canDownload: json['CanDownload'] as bool?,
  chapters:
      (json['Chapters'] as List<dynamic>?)
          ?.map((e) => ChapterInfo.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  trickplay:
      (json['Trickplay'] as Map<String, dynamic>?)?.map(
        (k, e) => MapEntry(
          k,
          (e as Map<String, dynamic>).map(
            (k, e) =>
                MapEntry(k, TrickplayInfo.fromJson(e as Map<String, dynamic>)),
          ),
        ),
      ) ??
      const {},
  genres:
      (json['Genres'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  taglines:
      (json['Taglines'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  communityRating: (json['CommunityRating'] as num?)?.toDouble(),
  status: json['Status'] as String?,
  endDate: json['EndDate'] == null
      ? null
      : DateTime.parse(json['EndDate'] as String),
  studios:
      (json['Studios'] as List<dynamic>?)
          ?.map((e) => NameGuidPair.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  people:
      (json['People'] as List<dynamic>?)
          ?.map((e) => BaseItemPerson.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  parentBackdropItemId: json['ParentBackdropItemId'] as String?,
  parentBackdropImageTags:
      (json['ParentBackdropImageTags'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
);

const _$BaseItemDtoFieldMap = <String, String>{
  'id': 'Id',
  'name': 'Name',
  'type': 'Type',
  'collectionType': 'CollectionType',
  'overview': 'Overview',
  'productionYear': 'ProductionYear',
  'officialRating': 'OfficialRating',
  'runTimeTicks': 'RunTimeTicks',
  'indexNumber': 'IndexNumber',
  'parentIndexNumber': 'ParentIndexNumber',
  'seriesId': 'SeriesId',
  'seriesName': 'SeriesName',
  'seasonId': 'SeasonId',
  'seasonName': 'SeasonName',
  'seriesPrimaryImageTag': 'SeriesPrimaryImageTag',
  'albumArtist': 'AlbumArtist',
  'albumId': 'AlbumId',
  'album': 'Album',
  'albumPrimaryImageTag': 'AlbumPrimaryImageTag',
  'imageTags': 'ImageTags',
  'backdropImageTags': 'BackdropImageTags',
  'userData': 'UserData',
  'childCount': 'ChildCount',
  'mediaStreams': 'MediaStreams',
  'mediaSources': 'MediaSources',
  'canDownload': 'CanDownload',
  'chapters': 'Chapters',
  'trickplay': 'Trickplay',
  'genres': 'Genres',
  'taglines': 'Taglines',
  'communityRating': 'CommunityRating',
  'status': 'Status',
  'endDate': 'EndDate',
  'studios': 'Studios',
  'people': 'People',
  'parentBackdropItemId': 'ParentBackdropItemId',
  'parentBackdropImageTags': 'ParentBackdropImageTags',
};

Map<String, dynamic> _$BaseItemDtoToJson(_BaseItemDto instance) =>
    <String, dynamic>{
      'Id': instance.id,
      'Name': instance.name,
      'Type': _$BaseItemKindEnumMap[instance.type]!,
      'CollectionType': ?instance.collectionType,
      'Overview': ?instance.overview,
      'ProductionYear': ?instance.productionYear,
      'OfficialRating': ?instance.officialRating,
      'RunTimeTicks': ?instance.runTimeTicks,
      'IndexNumber': ?instance.indexNumber,
      'ParentIndexNumber': ?instance.parentIndexNumber,
      'SeriesId': ?instance.seriesId,
      'SeriesName': ?instance.seriesName,
      'SeasonId': ?instance.seasonId,
      'SeasonName': ?instance.seasonName,
      'SeriesPrimaryImageTag': ?instance.seriesPrimaryImageTag,
      'AlbumArtist': ?instance.albumArtist,
      'AlbumId': ?instance.albumId,
      'Album': ?instance.album,
      'AlbumPrimaryImageTag': ?instance.albumPrimaryImageTag,
      'ImageTags': instance.imageTags,
      'BackdropImageTags': instance.backdropImageTags,
      'UserData': ?instance.userData?.toJson(),
      'ChildCount': ?instance.childCount,
      'MediaStreams': instance.mediaStreams.map((e) => e.toJson()).toList(),
      'MediaSources': instance.mediaSources.map((e) => e.toJson()).toList(),
      'CanDownload': ?instance.canDownload,
      'Chapters': instance.chapters.map((e) => e.toJson()).toList(),
      'Trickplay': instance.trickplay.map(
        (k, e) => MapEntry(k, e.map((k, e) => MapEntry(k, e.toJson()))),
      ),
      'Genres': instance.genres,
      'Taglines': instance.taglines,
      'CommunityRating': ?instance.communityRating,
      'Status': ?instance.status,
      'EndDate': ?instance.endDate?.toIso8601String(),
      'Studios': instance.studios.map((e) => e.toJson()).toList(),
      'People': instance.people.map((e) => e.toJson()).toList(),
      'ParentBackdropItemId': ?instance.parentBackdropItemId,
      'ParentBackdropImageTags': instance.parentBackdropImageTags,
    };

const _$BaseItemKindEnumMap = {
  BaseItemKind.movie: 'Movie',
  BaseItemKind.series: 'Series',
  BaseItemKind.season: 'Season',
  BaseItemKind.episode: 'Episode',
  BaseItemKind.musicAlbum: 'MusicAlbum',
  BaseItemKind.musicArtist: 'MusicArtist',
  BaseItemKind.audio: 'Audio',
  BaseItemKind.collectionFolder: 'CollectionFolder',
  BaseItemKind.folder: 'Folder',
  BaseItemKind.boxSet: 'BoxSet',
  BaseItemKind.userView: 'UserView',
  BaseItemKind.video: 'Video',
  BaseItemKind.book: 'Book',
  BaseItemKind.unknown: 'Unknown',
};
