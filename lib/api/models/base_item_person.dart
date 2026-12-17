import 'package:freezed_annotation/freezed_annotation.dart';

import '../json_shape.dart';

part 'base_item_person.freezed.dart';
part 'base_item_person.g.dart';

/// Someone in an item's cast or crew: their name, the part they played
/// (Actor) or what they did (Director, Writer...), and their photo's tag.
@freezed
abstract class BaseItemPerson with _$BaseItemPerson {
  const factory BaseItemPerson({
    required String id,
    required String name,
    String? role,

    /// Actor, Director, Writer, GuestStar...
    String? type,
    String? primaryImageTag,
  }) = _BaseItemPerson;

  factory BaseItemPerson.fromJson(Map<String, dynamic> json) =>
      _$BaseItemPersonFromJson(json);

  static const jsonShape = JsonShape(_$BaseItemPersonFieldMap);
}

/// A studio or network, by name.
@freezed
abstract class NameGuidPair with _$NameGuidPair {
  const factory NameGuidPair({required String name, String? id}) =
      _NameGuidPair;

  factory NameGuidPair.fromJson(Map<String, dynamic> json) =>
      _$NameGuidPairFromJson(json);

  static const jsonShape = JsonShape(_$NameGuidPairFieldMap);
}
