import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/failure.dart';
import '../../../core/log.dart';
import '../data/book_repository.dart';

final readingDirectionsProvider =
    AsyncNotifierProvider<ReadingDirections, Map<String, bool>>(
      ReadingDirections.new,
    );

/// The reading direction chosen for each book, by item id: true for right
/// to left (a manga), false for left to right. Only books the user chose
/// one for: the others go as they say ([BookDocument.rightToLeft]). Per
/// book, not a preference for all of them: one library holds manga and
/// western comics side by side. Kept on this device, in one entry of the
/// reader's store.
class ReadingDirections extends AsyncNotifier<Map<String, bool>> {
  static const _key = 'directions';

  @override
  Future<Map<String, bool>> build() async {
    final raw = await ref.read(readerStoreProvider).read(_key);
    if (raw == null) return const {};
    try {
      return {
        for (final MapEntry(:key, :value)
            in (jsonDecode(raw) as Map<String, dynamic>).entries)
          if (value is bool) key: value,
      };
    } on Object catch (e) {
      log.warning('reader', 'reading directions unreadable, dropped', e);
      return const {};
    }
  }

  /// Book [itemId] read right to left, or not; shown at once. A failure to
  /// store it only means it is not remembered next time.
  Future<void> set(String itemId, {required bool rightToLeft}) async {
    final now = state.value ?? await future;
    if (now[itemId] == rightToLeft) return;
    final next = {...now, itemId: rightToLeft};
    state = AsyncData(next);
    try {
      await ref.read(readerStoreProvider).write(_key, jsonEncode(next));
    } on Failure catch (e) {
      log.warning('reader', 'could not store the reading direction', e);
    }
  }
}
