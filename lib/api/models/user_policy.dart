import 'package:freezed_annotation/freezed_annotation.dart';

import '../json_shape.dart';

part 'user_policy.freezed.dart';
part 'user_policy.g.dart';

/// What the server's administrator lets a user do: the parts the app
/// follows.
@freezed
abstract class UserPolicy with _$UserPolicy {
  const factory UserPolicy({
    /// Off, the server still offers a converted video, and then refuses to
    /// make it (12.4).
    @Default(true) bool enableVideoPlaybackTranscoding,

    /// Off, the server refuses to give the user its files (downloads).
    @Default(true) bool enableContentDownloading,
  }) = _UserPolicy;

  factory UserPolicy.fromJson(Map<String, dynamic> json) =>
      _$UserPolicyFromJson(json);

  static const jsonShape = JsonShape(_$UserPolicyFieldMap);
}
