import 'package:freezed_annotation/freezed_annotation.dart';

import '../json_shape.dart';

part 'server_configuration.freezed.dart';
part 'server_configuration.g.dart';

/// The server's settings: only what decides whether a video left halfway
/// keeps its place. The defaults are 12.4's own.
@freezed
abstract class ServerConfiguration with _$ServerConfiguration {
  const factory ServerConfiguration({
    /// Left before this much of it (in %), it keeps no place.
    @Default(5) int minResumePct,

    /// Left after this much of it (in %), it counts as watched.
    @Default(90) int maxResumePct,

    /// Shorter than this, it keeps no place: it counts as watched.
    @Default(300) int minResumeDurationSeconds,
  }) = _ServerConfiguration;

  factory ServerConfiguration.fromJson(Map<String, dynamic> json) =>
      _$ServerConfigurationFromJson(json);

  static const jsonShape = JsonShape(_$ServerConfigurationFieldMap);
}
