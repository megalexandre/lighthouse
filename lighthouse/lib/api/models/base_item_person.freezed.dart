// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'base_item_person.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$BaseItemPerson {

 String get id; String get name; String? get role;/// Actor, Director, Writer, GuestStar...
 String? get type; String? get primaryImageTag;
/// Create a copy of BaseItemPerson
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BaseItemPersonCopyWith<BaseItemPerson> get copyWith => _$BaseItemPersonCopyWithImpl<BaseItemPerson>(this as BaseItemPerson, _$identity);

  /// Serializes this BaseItemPerson to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BaseItemPerson&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.role, role) || other.role == role)&&(identical(other.type, type) || other.type == type)&&(identical(other.primaryImageTag, primaryImageTag) || other.primaryImageTag == primaryImageTag));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,role,type,primaryImageTag);

@override
String toString() {
  return 'BaseItemPerson(id: $id, name: $name, role: $role, type: $type, primaryImageTag: $primaryImageTag)';
}


}

/// @nodoc
abstract mixin class $BaseItemPersonCopyWith<$Res>  {
  factory $BaseItemPersonCopyWith(BaseItemPerson value, $Res Function(BaseItemPerson) _then) = _$BaseItemPersonCopyWithImpl;
@useResult
$Res call({
 String id, String name, String? role, String? type, String? primaryImageTag
});




}
/// @nodoc
class _$BaseItemPersonCopyWithImpl<$Res>
    implements $BaseItemPersonCopyWith<$Res> {
  _$BaseItemPersonCopyWithImpl(this._self, this._then);

  final BaseItemPerson _self;
  final $Res Function(BaseItemPerson) _then;

/// Create a copy of BaseItemPerson
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? role = freezed,Object? type = freezed,Object? primaryImageTag = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,role: freezed == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as String?,type: freezed == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String?,primaryImageTag: freezed == primaryImageTag ? _self.primaryImageTag : primaryImageTag // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [BaseItemPerson].
extension BaseItemPersonPatterns on BaseItemPerson {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BaseItemPerson value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BaseItemPerson() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BaseItemPerson value)  $default,){
final _that = this;
switch (_that) {
case _BaseItemPerson():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BaseItemPerson value)?  $default,){
final _that = this;
switch (_that) {
case _BaseItemPerson() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String? role,  String? type,  String? primaryImageTag)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BaseItemPerson() when $default != null:
return $default(_that.id,_that.name,_that.role,_that.type,_that.primaryImageTag);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String? role,  String? type,  String? primaryImageTag)  $default,) {final _that = this;
switch (_that) {
case _BaseItemPerson():
return $default(_that.id,_that.name,_that.role,_that.type,_that.primaryImageTag);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String? role,  String? type,  String? primaryImageTag)?  $default,) {final _that = this;
switch (_that) {
case _BaseItemPerson() when $default != null:
return $default(_that.id,_that.name,_that.role,_that.type,_that.primaryImageTag);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _BaseItemPerson implements BaseItemPerson {
  const _BaseItemPerson({required this.id, required this.name, this.role, this.type, this.primaryImageTag});
  factory _BaseItemPerson.fromJson(Map<String, dynamic> json) => _$BaseItemPersonFromJson(json);

@override final  String id;
@override final  String name;
@override final  String? role;
/// Actor, Director, Writer, GuestStar...
@override final  String? type;
@override final  String? primaryImageTag;

/// Create a copy of BaseItemPerson
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BaseItemPersonCopyWith<_BaseItemPerson> get copyWith => __$BaseItemPersonCopyWithImpl<_BaseItemPerson>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BaseItemPersonToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _BaseItemPerson&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.role, role) || other.role == role)&&(identical(other.type, type) || other.type == type)&&(identical(other.primaryImageTag, primaryImageTag) || other.primaryImageTag == primaryImageTag));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,role,type,primaryImageTag);

@override
String toString() {
  return 'BaseItemPerson(id: $id, name: $name, role: $role, type: $type, primaryImageTag: $primaryImageTag)';
}


}

/// @nodoc
abstract mixin class _$BaseItemPersonCopyWith<$Res> implements $BaseItemPersonCopyWith<$Res> {
  factory _$BaseItemPersonCopyWith(_BaseItemPerson value, $Res Function(_BaseItemPerson) _then) = __$BaseItemPersonCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String? role, String? type, String? primaryImageTag
});




}
/// @nodoc
class __$BaseItemPersonCopyWithImpl<$Res>
    implements _$BaseItemPersonCopyWith<$Res> {
  __$BaseItemPersonCopyWithImpl(this._self, this._then);

  final _BaseItemPerson _self;
  final $Res Function(_BaseItemPerson) _then;

/// Create a copy of BaseItemPerson
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? role = freezed,Object? type = freezed,Object? primaryImageTag = freezed,}) {
  return _then(_BaseItemPerson(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,role: freezed == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as String?,type: freezed == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String?,primaryImageTag: freezed == primaryImageTag ? _self.primaryImageTag : primaryImageTag // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$NameGuidPair {

 String get name; String? get id;
/// Create a copy of NameGuidPair
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NameGuidPairCopyWith<NameGuidPair> get copyWith => _$NameGuidPairCopyWithImpl<NameGuidPair>(this as NameGuidPair, _$identity);

  /// Serializes this NameGuidPair to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is NameGuidPair&&(identical(other.name, name) || other.name == name)&&(identical(other.id, id) || other.id == id));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,name,id);

@override
String toString() {
  return 'NameGuidPair(name: $name, id: $id)';
}


}

/// @nodoc
abstract mixin class $NameGuidPairCopyWith<$Res>  {
  factory $NameGuidPairCopyWith(NameGuidPair value, $Res Function(NameGuidPair) _then) = _$NameGuidPairCopyWithImpl;
@useResult
$Res call({
 String name, String? id
});




}
/// @nodoc
class _$NameGuidPairCopyWithImpl<$Res>
    implements $NameGuidPairCopyWith<$Res> {
  _$NameGuidPairCopyWithImpl(this._self, this._then);

  final NameGuidPair _self;
  final $Res Function(NameGuidPair) _then;

/// Create a copy of NameGuidPair
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? id = freezed,}) {
  return _then(_self.copyWith(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [NameGuidPair].
extension NameGuidPairPatterns on NameGuidPair {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _NameGuidPair value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _NameGuidPair() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _NameGuidPair value)  $default,){
final _that = this;
switch (_that) {
case _NameGuidPair():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _NameGuidPair value)?  $default,){
final _that = this;
switch (_that) {
case _NameGuidPair() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  String? id)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _NameGuidPair() when $default != null:
return $default(_that.name,_that.id);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  String? id)  $default,) {final _that = this;
switch (_that) {
case _NameGuidPair():
return $default(_that.name,_that.id);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  String? id)?  $default,) {final _that = this;
switch (_that) {
case _NameGuidPair() when $default != null:
return $default(_that.name,_that.id);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _NameGuidPair implements NameGuidPair {
  const _NameGuidPair({required this.name, this.id});
  factory _NameGuidPair.fromJson(Map<String, dynamic> json) => _$NameGuidPairFromJson(json);

@override final  String name;
@override final  String? id;

/// Create a copy of NameGuidPair
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$NameGuidPairCopyWith<_NameGuidPair> get copyWith => __$NameGuidPairCopyWithImpl<_NameGuidPair>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$NameGuidPairToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _NameGuidPair&&(identical(other.name, name) || other.name == name)&&(identical(other.id, id) || other.id == id));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,name,id);

@override
String toString() {
  return 'NameGuidPair(name: $name, id: $id)';
}


}

/// @nodoc
abstract mixin class _$NameGuidPairCopyWith<$Res> implements $NameGuidPairCopyWith<$Res> {
  factory _$NameGuidPairCopyWith(_NameGuidPair value, $Res Function(_NameGuidPair) _then) = __$NameGuidPairCopyWithImpl;
@override @useResult
$Res call({
 String name, String? id
});




}
/// @nodoc
class __$NameGuidPairCopyWithImpl<$Res>
    implements _$NameGuidPairCopyWith<$Res> {
  __$NameGuidPairCopyWithImpl(this._self, this._then);

  final _NameGuidPair _self;
  final $Res Function(_NameGuidPair) _then;

/// Create a copy of NameGuidPair
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? id = freezed,}) {
  return _then(_NameGuidPair(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
