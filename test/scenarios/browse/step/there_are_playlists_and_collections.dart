import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/models/base_item_dto.dart';

import 'world.dart';

/// Usage: Given there are playlists and collections
///
/// The server's 'Playlists' and 'Collections', first among the libraries
/// (a user can order them so in jellyfin-web).
Future<void> thereArePlaylistsAndCollections(WidgetTester tester) async {
  app.library.viewItems = [
    const BaseItemDto(
      id: 'view-playlists',
      name: 'Playlists',
      type: BaseItemKind.collectionFolder,
      collectionType: 'playlists',
    ),
    const BaseItemDto(
      id: 'view-collections',
      name: 'Collections',
      type: BaseItemKind.collectionFolder,
      collectionType: 'boxsets',
    ),
    ...app.library.viewItems,
  ];
}
