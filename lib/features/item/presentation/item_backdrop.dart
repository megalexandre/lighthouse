import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../api/models/base_item_dto.dart';
import '../../../core/window_size.dart';
import '../../library/data/library_repository.dart';
import '../../library/presentation/library_picture.dart';

/// The item's backdrop (a season's or an episode's: its series') behind
/// [child] (the top of its page), faint and fading into the page by its
/// bottom, so the page's own colours stay readable over it in a light
/// theme as in a dark one. Without a backdrop, just [child].
class ItemBackdrop extends ConsumerWidget {
  const ItemBackdrop({super.key, required this.item, required this.child});

  static const image = Key('item.backdrop');

  final BaseItemDto item;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final pixels = (width * MediaQuery.devicePixelRatioOf(context)).round();
      final url = ref
          .watch(libraryRepositoryProvider)
          .wideBackdropUrl(item, maxWidth: pixels);
      if (url == null) return child;
      final theme = Theme.of(context);
      final surface = theme.colorScheme.surface;
      final dark = theme.brightness == Brightness.dark;
      final wide = WindowSize.ofWidth(width).atLeast(WindowSize.medium);
      return Stack(
        children: [
          Positioned.fill(
            child: ExcludeSemantics(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Opacity(
                    opacity: dark ? 0.36 : 0.24,
                    child: LibraryPicture(
                      key: image,
                      url,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                  // Into the page at the bottom; on a wide window also at
                  // the left, behind the poster and the title.
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [surface.withValues(alpha: 0), surface],
                        stops: const [0.4, 1],
                      ),
                    ),
                  ),
                  if (wide)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            surface.withValues(alpha: 0.7),
                            surface.withValues(alpha: 0),
                          ],
                          stops: const [0, 0.6],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          child,
        ],
      );
    },
  );
}
