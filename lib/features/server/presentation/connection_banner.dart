import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../router.dart';
import '../../../widgets/focus_ring.dart';
import '../../auth/application/auth_controller.dart';
import '../../offline/application/offline_providers.dart';
import '../application/connection_controller.dart';

/// Above every screen: a strip saying the server cannot be reached while
/// the app keeps trying, with "Retry now". Gone as soon as it answers.
///
/// With downloads to show ([offlineProvider]) being away is no trouble: the
/// strip is quiet, and leaves the player and the reader alone.
class ConnectionBanner extends ConsumerWidget {
  const ConnectionBanner({super.key, required this.child});

  static const banner = Key('connection.banner');
  static const retryButton = Key('connection.retry');

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(connectionProvider);
    final server = ref.watch(authControllerProvider).value?.server;
    if (status.reachable) return child;
    final offline = ref.watch(offlineProvider);
    if (!offline) return _strip(context, ref, server?.name, offline: false);
    final router = ref.watch(routerProvider);
    return ListenableBuilder(
      listenable: router.routerDelegate,
      builder: (context, _) {
        final matches = router.routerDelegate.currentConfiguration;
        return matches.isNotEmpty &&
                Routes.fillsScreen(matches.last.matchedLocation)
            ? _strip(context, ref, null, offline: true, hidden: true)
            : _strip(context, ref, null, offline: true);
      },
    );
  }

  /// [hidden]: the same tree without the strip, so that the screens below
  /// are not built anew when it comes and goes.
  Widget _strip(
    BuildContext context,
    WidgetRef ref,
    String? server, {
    required bool offline,
    bool hidden = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final ground = offline
        ? scheme.surfaceContainerHigh
        : scheme.errorContainer;
    final ink = offline ? scheme.onSurface : scheme.onErrorContainer;
    return Column(
      children: [
        if (!hidden)
          Material(
            key: banner,
            color: ground,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Row(
                  children: [
                    Icon(Icons.cloud_off, color: ink),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        offline
                            ? context.l10n.offlineStrip
                            : context.l10n.offlineBanner(
                                server ?? context.l10n.theServer,
                              ),
                        style: TextStyle(color: ink),
                      ),
                    ),
                    TextButton(
                      key: retryButton,
                      onPressed: () => unawaited(
                        ref.read(connectionProvider.notifier).retryNow(),
                      ),
                      child: Text(context.l10n.retryNow),
                    ).withFocusRing(context),
                  ],
                ),
              ),
            ),
          ),
        Expanded(
          key: const ValueKey('connection.child'),
          // The strip already keeps clear of the status bar.
          child: MediaQuery.removePadding(
            context: context,
            removeTop: !hidden,
            child: child,
          ),
        ),
      ],
    );
  }
}
