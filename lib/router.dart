import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'features/auth/application/auth_controller.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/downloads/presentation/downloads_screen.dart';
import 'features/home/presentation/home_screen.dart';
import 'features/item/presentation/item_screen.dart';
import 'features/library/presentation/libraries_screen.dart';
import 'features/library/presentation/library_screen.dart';
import 'features/player/presentation/player_screen.dart';
import 'features/reader/presentation/reader_screen.dart';
import 'features/search/presentation/search_screen.dart';
import 'features/server/presentation/connect_screen.dart';
import 'features/settings/presentation/settings_screen.dart';
import 'widgets/loading_ring.dart';

abstract final class Routes {
  static const splash = '/splash';
  static const connect = '/connect';
  static const login = '/login';
  static const home = '/';

  /// A library or folder as a grid.
  static String library(String id) => '/library/$id';

  /// The detail page of an item.
  static String item(String id) => '/item/$id';

  static const search = '/search';

  /// The user's libraries (a phone's navigation; wider windows have them
  /// as the top bar's tabs).
  static const libraries = '/libraries';

  /// The search screen, already searching for [term].
  static String searchFor(String term) =>
      Uri(path: search, queryParameters: {'q': term}).toString();
  static const settings = '/settings';

  /// What is kept on this device.
  static const downloads = '/downloads';

  /// Whether [location] shows a video or a book, over the whole screen.
  static bool fillsScreen(String location) =>
      location.startsWith('/play/') || location.startsWith('/read/');

  /// Reads a book.
  static String read(String id) => '/read/$id';

  /// Plays an item, from [start] (default: the beginning).
  static String play(String id, {Duration start = Duration.zero}) =>
      start == Duration.zero
      ? '/play/$id'
      : '/play/$id?start=${start.inMilliseconds}';
}

/// Where [auth] lets the user be, given they asked for [location].
/// Null means "stay".
String? authRedirect(AsyncValue<AuthState> auth, String location) {
  final state = auth.value;
  final String target;
  if (state == null) {
    target = Routes.splash; // still restoring the session
  } else if (state.signedIn) {
    const signedOutOnly = {Routes.splash, Routes.connect, Routes.login};
    return signedOutOnly.contains(location) ? Routes.home : null;
  } else if (state.server == null) {
    target = Routes.connect;
  } else {
    target = Routes.login;
  }
  return location == target ? null : target;
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(authControllerProvider, (_, _) => refresh.value++);

  final router = GoRouter(
    initialLocation: Routes.home,
    refreshListenable: refresh,
    redirect: (context, state) =>
        authRedirect(ref.read(authControllerProvider), state.matchedLocation),
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const _Splash()),
      GoRoute(path: Routes.connect, builder: (_, _) => const ConnectScreen()),
      GoRoute(path: Routes.login, builder: (_, _) => const LoginScreen()),
      GoRoute(
        path: Routes.home,
        builder: (_, _) => const HomeScreen(),
        // Under home, so the back button always leads back there.
        routes: [
          GoRoute(
            path: 'library/:id',
            builder: (_, state) =>
                LibraryScreen(parentId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'item/:id',
            builder: (_, state) =>
                ItemScreen(itemId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'search',
            builder: (_, state) => SearchScreen(
              initialQuery: state.uri.queryParameters['q'] ?? '',
            ),
          ),
          GoRoute(path: 'settings', builder: (_, _) => const SettingsScreen()),
          GoRoute(
            path: 'downloads',
            builder: (_, _) => const DownloadsScreen(),
          ),
          GoRoute(
            path: 'libraries',
            builder: (_, _) => const LibrariesScreen(),
          ),
          GoRoute(
            path: 'read/:id',
            builder: (_, state) =>
                ReaderScreen(itemId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'play/:id',
            builder: (_, state) => PlayerScreen(
              request: (
                itemId: state.pathParameters['id']!,
                start: Duration(
                  milliseconds:
                      int.tryParse(state.uri.queryParameters['start'] ?? '') ??
                      0,
                ),
              ),
            ),
          ),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: LoadingRing()));
}
