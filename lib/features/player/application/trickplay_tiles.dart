import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../downloads/application/local_media.dart';
import '../data/playback_repository.dart';
import 'trickplay.dart';

/// Where thumbnails come from: a downloaded item's from this device, any
/// other's from the server.
final trickplayTilesProvider = Provider<TileFetcher>(
  (ref) =>
      (
        itemId, {
        required mediaSourceId,
        required width,
        required index,
      }) async =>
          await ref.read(localMediaProvider).thumbnails(itemId, width, index) ??
          await ref
              .read(playbackRepositoryProvider)
              .trickplayTile(
                itemId,
                mediaSourceId: mediaSourceId,
                width: width,
                index: index,
              ),
);
