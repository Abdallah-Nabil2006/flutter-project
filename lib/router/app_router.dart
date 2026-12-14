import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/catalog_item.dart';
import '../providers/profile_provider.dart';
import '../screens/catalog_screen.dart';
import '../screens/favorites_screen.dart';
import '../screens/item_details_screen.dart';
import '../screens/setup_screen.dart';
import '../screens/startup_screen.dart';
import '../widgets/app_shell.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    _subscription = ref.listen<AsyncValue<ProfileState>>(
      profileProvider,
      (_, __) => notifyListeners(),
    );
  }

  late final ProviderSubscription<AsyncValue<ProfileState>> _subscription;

  @override
  void dispose() {
    _subscription.close();
    super.dispose();
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);

  final router = GoRouter(
    initialLocation: '/startup',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final profileAsync = ref.read(profileProvider);
      final location = state.matchedLocation;

      final profileName = profileAsync.valueOrNull?.profileName?.trim();
      final hasProfile = profileName != null && profileName.isNotEmpty;

      if (profileAsync.isLoading || profileAsync.hasError) {
        if (hasProfile &&
            location != '/' &&
            location != '/startup' &&
            location != '/setup') {
          return null;
        }
        return location == '/startup' ? null : '/startup';
      }

      if (!hasProfile) {
        return location == '/setup' ? null : '/setup';
      }

      if (location == '/' || location == '/startup' || location == '/setup') {
        return '/catalog';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/startup',
        name: 'startup',
        builder: (context, state) => const StartupScreen(),
      ),
      GoRoute(
        path: '/setup',
        name: 'setup',
        builder: (context, state) => const SetupScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/catalog',
                name: 'catalog',
                builder: (context, state) => const CatalogScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/favorites',
                name: 'favorites',
                builder: (context, state) => const FavoritesScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/item/:id',
        name: 'itemDetails',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          final extra = state.extra;
          final item = extra is CatalogItem && extra.id == id ? extra : null;
          return ItemDetailsScreen(
            itemId: id,
            initialItem: item,
          );
        },
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    refreshNotifier.dispose();
  });

  return router;
});
