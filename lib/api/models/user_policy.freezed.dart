// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'user_policy.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$UserPolicy {

/// Off, the server still offers a converted video, and then refuses to
/// make it (12.4).
 bool get enableVideoPlaybackTranscoding;/// Off, the server refuses to give the user its files (downloads).
 bool get enableContentDownloading;
/// Create a copy of UserPolicy
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UserPolicyCopyWith<UserPolicy> get copyWith => _$UserPolicyCopyWithImpl<UserPolicy>(this as UserPolicy, _$identity);

  /// Serializes this UserPolicy to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UserPolicy&&(identical(other.enableVideoPlaybackTranscoding, enableVideoPlaybackTranscoding) || other.enableVideoPlaybackTranscoding == enableVideoPlaybackTranscoding)&&(identical(other.enableContentDownloading, enableContentDownloading) || other.enableContentDownloading == enableContentDownloading));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,enableVideoPlaybackTranscoding,enableContentDownloading);

@override
String toString() {
  return 'UserPolicy(enableVideoPlaybackTranscoding: $enableVideoPlaybackTranscoding, enableContentDownloading: $enableContentDownloading)';
}


}

/// @nodoc
abstract mixin class $UserPolicyCopyWith<$Res>  {
  factory $UserPolicyCopyWith(UserPolicy value, $Res Function(UserPolicy) _then) = _$UserPolicyCopyWithImpl;
@useResult
$Res call({
 bool enableVideoPlaybackTranscoding, bool enableContentDownloading
});




}
/// @nodoc
class _$UserPolicyCopyWithImpl<$Res>
    implements $UserPolicyCopyWith<$Res> {
  _$UserPolicyCopyWithImpl(this._self, this._then);

  final UserPolicy _self;
  final $Res Function(UserPolicy) _then;

/// Create a copy of UserPolicy
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? enableVideoPlaybackTranscoding = null,Object? enableContentDownloading = null,}) {
  return _then(_self.copyWith(
enableVideoPlaybackTranscoding: null == enableVideoPlaybackTranscoding ? _self.enableVideoPlaybackTranscoding : enableVideoPlaybackTranscoding // ignore: cast_nullable_to_non_nullable
as bool,enableContentDownloading: null == enableContentDownloading ? _self.enableContentDownloading : enableContentDownloading // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [UserPolicy].
extension UserPolicyPatterns on UserPolicy {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UserPolicy value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UserPolicy() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UserPolicy value)  $default,){
final _that = this;
switch (_that) {
case _UserPolicy():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UserPolicy value)?  $default,){
final _that = this;
switch (_that) {
case _UserPolicy() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool enableVideoPlaybackTranscoding,  bool enableContentDownloading)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UserPolicy() when $default != null:
return $default(_that.enableVideoPlaybackTranscoding,_that.enableContentDownloading);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool enableVideoPlaybackTranscoding,  bool enableContentDownloading)  $default,) {final _that = this;
switch (_that) {
case _UserPolicy():
return $default(_that.enableVideoPlaybackTranscoding,_that.enableContentDownloading);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool enableVideoPlaybackTranscoding,  bool enableContentDownloading)?  $default,) {final _that = this;
switch (_that) {
case _UserPolicy() when $default != null:
return $default(_that.enableVideoPlaybackTranscoding,_that.enableContentDownloading);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _UserPolicy implements UserPolicy {
  const _UserPolicy({this.enableVideoPlaybackTranscoding = true, this.enableContentDownloading = true});
  factory _UserPolicy.fromJson(Map<String, dynamic> json) => _$UserPolicyFromJson(json);

/// Off, the server still offers a converted video, and then refuses to
/// make it (12.4).
@override@JsonKey() final  bool enableVideoPlaybackTranscoding;
/// Off, the server refuses to give the user its files (downloads).
@override@JsonKey() final  bool enableContentDownloading;

/// Create a copy of UserPolicy
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UserPolicyCopyWith<_UserPolicy> get copyWith => __$UserPolicyCopyWithImpl<_UserPolicy>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UserPolicyToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _UserPolicy&&(identical(other.enableVideoPlaybackTranscoding, enableVideoPlaybackTranscoding) || other.enableVideoPlaybackTranscoding == enableVideoPlaybackTranscoding)&&(identical(other.enableContentDownloading, enableContentDownloading) || other.enableContentDownloading == enableContentDownloading));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,enableVideoPlaybackTranscoding,enableContentDownloading);

@override
String toString() {
  return 'UserPolicy(enableVideoPlaybackTranscoding: $enableVideoPlaybackTranscoding, enableContentDownloading: $enableContentDownloading)';
}


}

/// @nodoc
abstract mixin class _$UserPolicyCopyWith<$Res> implements $UserPolicyCopyWith<$Res> {
  factory _$UserPolicyCopyWith(_UserPolicy value, $Res Function(_UserPolicy) _then) = __$UserPolicyCopyWithImpl;
@override @useResult
$Res call({
 bool enableVideoPlaybackTranscoding, bool enableContentDownloading
});




}
/// @nodoc
class __$UserPolicyCopyWithImpl<$Res>
    implements _$UserPolicyCopyWith<$Res> {
  __$UserPolicyCopyWithImpl(this._self, this._then);

  final _UserPolicy _self;
  final $Res Function(_UserPolicy) _then;

/// Create a copy of UserPolicy
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? enableVideoPlaybackTranscoding = null,Object? enableContentDownloading = null,}) {
  return _then(_UserPolicy(
enableVideoPlaybackTranscoding: null == enableVideoPlaybackTranscoding ? _self.enableVideoPlaybackTranscoding : enableVideoPlaybackTranscoding // ignore: cast_nullable_to_non_nullable
as bool,enableContentDownloading: null == enableContentDownloading ? _self.enableContentDownloading : enableContentDownloading // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
