import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../api/models/culture_dto.dart';
import '../../../api/models/user_configuration.dart';
import '../../streaming/domain/quality_choice.dart';
import '../data/settings_repository.dart';

/// The signed-in user's server settings. Changing one saves it on the
/// server; the state follows once the server took it.
final userConfigurationProvider =
    AsyncNotifierProvider<UserConfigurationController, UserConfiguration>(
      UserConfigurationController.new,
    );

class UserConfigurationController extends AsyncNotifier<UserConfiguration> {
  @override
  Future<UserConfiguration> build() =>
      ref.watch(settingsRepositoryProvider).userConfiguration();

  Future<void> change({
    String? audioLanguage,
    String? subtitleLanguage,
    SubtitlePlaybackMode? subtitleMode,
    bool? nextEpisodeAutoPlay,
  }) async {
    final saved = await ref
        .read(settingsRepositoryProvider)
        .updateUserConfiguration(
          audioLanguage: audioLanguage,
          subtitleLanguage: subtitleLanguage,
          subtitleMode: subtitleMode,
          nextEpisodeAutoPlay: nextEpisodeAutoPlay,
        );
    if (ref.mounted) state = AsyncData(saved);
  }
}

final languagesProvider = FutureProvider.autoDispose<List<CultureDto>>(
  (ref) => ref.watch(settingsRepositoryProvider).languages(),
);

/// This device's streaming quality.
final qualityProvider = AsyncNotifierProvider<QualityController, QualityChoice>(
  QualityController.new,
);

class QualityController extends AsyncNotifier<QualityChoice> {
  @override
  Future<QualityChoice> build() =>
      ref.watch(settingsRepositoryProvider).quality();

  Future<void> set(QualityChoice quality) async {
    await ref.read(settingsRepositoryProvider).setQuality(quality);
    if (ref.mounted) state = AsyncData(quality);
  }
}

/// Which swipes the player answers on touch (this device's).
final swipeSettingsProvider =
    AsyncNotifierProvider<SwipeSettingsController, SwipeSettings>(
      SwipeSettingsController.new,
    );

class SwipeSettingsController extends AsyncNotifier<SwipeSettings> {
  @override
  Future<SwipeSettings> build() =>
      ref.watch(settingsRepositoryProvider).swipes();

  Future<void> set(SwipeSettings swipes) async {
    await ref.read(settingsRepositoryProvider).setSwipes(swipes);
    if (ref.mounted) state = AsyncData(swipes);
  }
}
