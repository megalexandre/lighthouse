import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../api/models/base_item_dto.dart';
import '../../../core/failure.dart';
import '../../../core/log.dart';
import '../../library/data/library_repository.dart';

/// The book to read after [bookId]: the next volume of its series (see
/// [LibraryRepository.nextInSeries]). Null without one, and when it cannot
/// be found (logged): the reader then only says the book has ended.
final nextBookProvider = FutureProvider.autoDispose
    .family<BaseItemDto?, String>((ref, bookId) async {
      final library = ref.watch(libraryRepositoryProvider);
      try {
        return await library.nextInSeries(bookId);
      } on Failure catch (e) {
        log.warning('reader', 'next book after $bookId not found', e);
        return null;
      }
    });
