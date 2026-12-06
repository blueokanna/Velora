import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app_keys.dart';
import '../features/bookshelf/bookshelf_page.dart';
import '../features/discover/discover_page.dart';
import '../features/reader/reader_page.dart';
import '../features/settings/settings_page.dart';
import '../features/sources/sources_page.dart';
import '../l10n/app_localizations.dart';
import '../src/rust/api/storage.dart' as rs;
import '../theme/material_symbols.dart';
import '../theme/motion.dart';
import '../widgets/responsive.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'velora-root');
  final shellNavigatorKey = GlobalKey<NavigatorState>(
    debugLabel: 'velora-shell',
  );
  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/bookshelf',
    routes: [
      ShellRoute(
        navigatorKey: shellNavigatorKey,
        builder: (context, state, child) => _Shell(state: state, child: child),
        routes: [
          GoRoute(path: '/bookshelf', builder: (c, s) => const BookshelfPage()),
          GoRoute(path: '/discover', builder: (c, s) => const DiscoverPage()),
          GoRoute(path: '/sources', builder: (c, s) => const SourcesPage()),
          GoRoute(path: '/settings', builder: (c, s) => const SettingsPage()),
        ],
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/reader',
        pageBuilder: _readerPage,
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/reader/:bookId',
        pageBuilder: _readerPage,
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

Page<void> _readerPage(BuildContext context, GoRouterState state) {
  final bookId =
      state.pathParameters['bookId'] ??
      state.uri.queryParameters['bookId'] ??
      '';
  final initialBook = state.extra;
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: M3Motion.duration(context, M3Motion.medium4),
    reverseTransitionDuration: M3Motion.duration(context, M3Motion.medium2),
    transitionsBuilder: M3Motion.routeTransition,
    child: ReaderPage(
      key: ValueKey(bookId),
      bookId: bookId,
      initialBook: initialBook is rs.BookshelfEntry ? initialBook : null,
    ),
  );
}

class _Shell extends StatelessWidget {
  final GoRouterState state;
  final Widget child;
  const _Shell({required this.state, required this.child});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final destinations = <_Dest>[
      _Dest(
        l10n.bookshelf,
        Symbols.menu_book_rounded,
        '/bookshelf',
        AppKeys.navBookshelf,
      ),
      _Dest(
        l10n.discover,
        Symbols.explore_rounded,
        '/discover',
        AppKeys.navDiscover,
      ),
      _Dest(
        l10n.bookSources,
        Symbols.cloud_rounded,
        '/sources',
        AppKeys.navSources,
      ),
      _Dest(
        l10n.settings,
        Symbols.settings_rounded,
        '/settings',
        AppKeys.navSettings,
      ),
    ];
    final loc = state.uri.toString();
    final selected = destinations.indexWhere((d) => loc.startsWith(d.path));
    final idx = selected < 0 ? 0 : selected;

    return AdaptiveNavigationScaffold(
      currentIndex: idx,
      onDestinationSelected: (i) => context.go(destinations[i].path),
      destinations: destinations
          .map(
            (d) => NavigationDestination(
              icon: KeyedSubtree(key: d.key, child: Icon(d.icon)),
              selectedIcon: KeyedSubtree(
                key: d.key,
                child: Icon(d.icon, fill: 1),
              ),
              label: d.label,
            ),
          )
          .toList(),
      body: child,
    );
  }
}

class _Dest {
  final String label;
  final IconData icon;
  final String path;
  final Key key;
  const _Dest(this.label, this.icon, this.path, this.key);
}
