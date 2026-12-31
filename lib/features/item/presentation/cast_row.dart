import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../api/models/base_item_dto.dart';
import '../../../api/models/base_item_person.dart';
import '../../../core/window_size.dart';
import '../../../l10n/l10n.dart';
import '../../library/data/library_repository.dart';
import '../../library/presentation/library_picture.dart';

/// The actors of an item, in billing order: a round photo (or initials),
/// the name and the part. Nothing when the server lists none.
class CastRow extends StatelessWidget {
  const CastRow({super.key, required this.item});

  static const row = Key('item.cast');

  /// At most this many: past the main cast a row says little.
  static const limit = 24;

  final BaseItemDto item;

  static const _photo = 96.0;

  @override
  Widget build(BuildContext context) {
    final cast = [
      for (final p in item.people)
        if (p.type == 'Actor' || p.type == 'GuestStar') p,
    ].take(limit).toList();
    if (cast.isEmpty) return const SizedBox.shrink();
    final margin = WindowSize.of(context).margin;
    return Padding(
      key: row,
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(margin, 0, margin, 12),
            child: Text(
              context.l10n.cast,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          SizedBox(
            // Photo, then two lines of name and one of the part.
            height: _photo + 72,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: margin),
              itemCount: cast.length,
              separatorBuilder: (_, _) => const SizedBox(width: 16),
              itemBuilder: (_, i) => _Person(person: cast[i], size: _photo),
            ),
          ),
        ],
      ),
    );
  }
}

class _Person extends ConsumerWidget {
  const _Person({required this.person, required this.size});

  final BaseItemPerson person;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final pixels = (size * MediaQuery.devicePixelRatioOf(context)).round();
    final url = ref
        .watch(libraryRepositoryProvider)
        .personImageUrl(person, maxWidth: pixels);
    final initials = ColoredBox(
      color: theme.colorScheme.surfaceContainerHigh,
      child: Center(
        child: Text(
          _initials(person.name),
          style: theme.textTheme.titleLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
    return SizedBox(
      width: size + 8,
      child: Column(
        children: [
          ClipOval(
            child: SizedBox.square(
              dimension: size,
              child: url == null
                  ? initials
                  : LibraryPicture(
                      url,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => initials,
                      frameBuilder: (_, child, frame, loaded) =>
                          loaded || frame != null ? child : initials,
                    ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            person.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          if (person.role case final String role when role.isNotEmpty)
            Text(
              role,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }

  static String _initials(String name) => name
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .take(2)
      .map((w) => w.characters.first.toUpperCase())
      .join();
}
