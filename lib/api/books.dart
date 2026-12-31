import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'jellyfin_api.dart';
import 'models/update_user_item_data_dto.dart';
import 'models/user_item_data_dto.dart';

extension BooksApi on JellyfinApi {
  /// Saves where the user is in a book, or was left in a video (zero
  /// takes it off Continue watching). The server keeps a book's place as
  /// a playback position: 12.4 gives a PDF or a comic a "length" of
  /// 10000 ticks per page (see reader/data/reading_position.dart).
  Future<UserItemDataDto> setPosition(
    String userId,
    String itemId,
    int positionTicks, {
    DateTime? at,
  }) => setUserData(
    userId,
    itemId,
    UpdateUserItemDataDto(
      playbackPositionTicks: positionTicks,
      lastPlayedDate: at?.toUtc(),
    ),
  );

  /// Changes what [data] says of the user's state for an item, and only
  /// that. The server writes it as it comes: its rules for a video's place
  /// (nothing kept of the first 5 %, watched from 90 % on) are for the
  /// playback reports only.
  Future<UserItemDataDto> setUserData(
    String userId,
    String itemId,
    UpdateUserItemDataDto data,
  ) => postJson(
    '/UserItems/$itemId/UserData',
    UserItemDataDto.fromJson,
    query: {'userId': userId},
    body: data.toJson(),
  );

  /// Downloads the book's file to [path].
  Future<void> downloadItem(String itemId, String path) =>
      guard((dio) => dio.download('/Items/$itemId/Download', path));

  /// The book's file, in memory: a browser has nowhere to save it.
  Future<Uint8List> downloadItemBytes(String itemId) => guard((dio) async {
    final res = await dio.get<List<int>>(
      '/Items/$itemId/Download',
      options: Options(responseType: ResponseType.bytes),
    );
    final data = res.data ?? const <int>[];
    return data is Uint8List ? data : Uint8List.fromList(data);
  });
}
