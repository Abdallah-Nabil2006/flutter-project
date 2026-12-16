import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_project/models/catalog_item.dart';
import 'package:flutter_project/providers/catalog_providers.dart';
import 'package:flutter_project/providers/profile_provider.dart';
import 'package:flutter_project/providers/tmdb_providers.dart';
import 'package:flutter_project/router/app_router.dart';
import 'package:flutter_project/screens/catalog_screen.dart';
import 'package:flutter_project/screens/favorites_screen.dart';
import 'package:flutter_project/screens/item_details_screen.dart';
import 'package:flutter_project/screens/setup_screen.dart';
import 'package:flutter_project/screens/startup_screen.dart';
import 'package:flutter_project/services/catalog_service.dart';
import 'package:flutter_project/services/tmdb_service.dart';
import 'package:flutter_project/widgets/app_shell.dart';

class _TestProfileController extends ProfileController {
  _TestProfileController(this._initialFuture);

  final Future<ProfileState> Function() _initialFuture;

  @override
  Future<ProfileState> build() => _initialFuture();
}

class _EmptyTmdbController extends TmdbController {
  @override
  Future<TmdbState> build() async => const TmdbState(hasMore: false);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget buildTestApp(ProviderContainer container) {
    return UncontrolledProviderScope(
      container: container,
      child: Consumer(
        builder: (context, ref, _) {
          final router = ref.watch(appRouterProvider);
          return MaterialApp.router(routerConfig: router);
        },
      ),
    );
  }

  testWidgets('Loading state keeps /startup and redirects protected routes', (
    tester,
  ) async {
    final completer = Completer<ProfileState>();
    final container = ProviderContainer(
      overrides: [
        profileProvider.overrideWith(
          () => _TestProfileController(() => completer.future),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(buildTestApp(container));
    await tester.pump();

    expect(find.byType(StartupScreen), findsOneWidget);

    container.read(appRouterProvider).go('/catalog');
    await tester.pump();
    expect(find.byType(StartupScreen), findsOneWidget);
    expect(find.byType(CatalogScreen), findsNothing);
  });

  testWidgets('Reloading a loaded profile keeps the current stable route', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        profileProvider.overrideWith(
          () => _TestProfileController(
            () async => const ProfileState(
              profileName: 'Khaled',
              isAuthenticated: true,
            ),
          ),
        ),
        tmdbControllerProvider.overrideWith(_EmptyTmdbController.new),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(buildTestApp(container));
    await tester.pumpAndSettle();
    container.read(appRouterProvider).go('/favorites');
    await tester.pumpAndSettle();
    expect(find.byType(FavoritesScreen), findsOneWidget);

    final profile = container.read(profileProvider);
    container.read(profileProvider.notifier).state =
        const AsyncLoading<ProfileState>().copyWithPrevious(profile);
    await tester.pump();

    expect(find.byType(FavoritesScreen), findsOneWidget);
    expect(find.byType(StartupScreen), findsNothing);
  });

  testWidgets('Error state stays on /startup and allows retry', (tester) async {
    var shouldFail = true;
    final container = ProviderContainer(
      overrides: [
        profileProvider.overrideWith(
          () => _TestProfileController(() async {
            if (shouldFail) {
              throw Exception('Storage failure');
            }
            return const ProfileState(
              profileName: 'Khaled',
              isAuthenticated: true,
            );
          }),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(buildTestApp(container));
    await tester.pumpAndSettle();

    expect(find.byType(StartupScreen), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.byType(CatalogScreen), findsOneWidget);
  });

  for (final profileName in <String?>[null, '', '   ']) {
    testWidgets(
      'Profile name "$profileName" redirects protected routes to /setup',
      (tester) async {
        final container = ProviderContainer(
          overrides: [
            profileProvider.overrideWith(
              () => _TestProfileController(
                () async => ProfileState(profileName: profileName),
              ),
            ),
            tmdbControllerProvider.overrideWith(_EmptyTmdbController.new),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(buildTestApp(container));
        await tester.pumpAndSettle();

        expect(find.byType(SetupScreen), findsOneWidget);

        container.read(appRouterProvider).go('/favorites');
        await tester.pumpAndSettle();
        expect(find.byType(SetupScreen), findsOneWidget);

        container.read(appRouterProvider).go('/item/42');
        await tester.pumpAndSettle();
        expect(find.byType(SetupScreen), findsOneWidget);
      },
    );
  }

  testWidgets(
    'Profile present redirects / and /setup to /catalog and supports shell navigation',
    (tester) async {
      final container = ProviderContainer(
        overrides: [
          profileProvider.overrideWith(
            () => _TestProfileController(
              () async => const ProfileState(
                profileName: 'Khaled',
                isAuthenticated: true,
              ),
            ),
          ),
          tmdbControllerProvider.overrideWith(_EmptyTmdbController.new),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(buildTestApp(container));
      await tester.pumpAndSettle();

      expect(find.byType(AppShell), findsOneWidget);
      expect(find.byType(CatalogScreen), findsOneWidget);

      container.read(appRouterProvider).go('/setup');
      await tester.pumpAndSettle();
      expect(find.byType(CatalogScreen), findsOneWidget);

      container.read(appRouterProvider).go('/');
      await tester.pumpAndSettle();
      expect(find.byType(CatalogScreen), findsOneWidget);

      await tester.tap(find.text('Favorites'));
      await tester.pumpAndSettle();
      expect(find.byType(FavoritesScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Item route uses CatalogItem extra when provided and falls back to ID lookup',
    (tester) async {
      const extraItem = CatalogItem(
        id: '10',
        title: 'Extra Item Title',
        description: 'Passed via route extra',
      );
      const fetchedItem = CatalogItem(
        id: '99',
        title: 'Fetched Item Title',
        description: 'Loaded via provider lookup',
      );

      final container = ProviderContainer(
        overrides: [
          profileProvider.overrideWith(
            () => _TestProfileController(
              () async => const ProfileState(
                profileName: 'Khaled',
                isAuthenticated: true,
              ),
            ),
          ),
          catalogItemProvider('99').overrideWith((ref) async => fetchedItem),
          tmdbMovieProvider('99').overrideWith((ref) async {
            throw const TmdbFailure.server();
          }),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(buildTestApp(container));
      await tester.pumpAndSettle();

      container.read(appRouterProvider).go('/item/10', extra: extraItem);
      await tester.pumpAndSettle();
      expect(find.byType(ItemDetailsScreen), findsOneWidget);
      expect(find.text('Extra Item Title'), findsWidgets);

      container.read(appRouterProvider).go('/item/99', extra: extraItem);
      await tester.pumpAndSettle();
      expect(find.byType(ItemDetailsScreen), findsOneWidget);
      expect(find.text('Fetched Item Title'), findsWidgets);
    },
  );

  testWidgets('Item errors show a safe message and retain the retry action', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        profileProvider.overrideWith(
          () => _TestProfileController(
            () async => const ProfileState(
              profileName: 'Khaled',
              isAuthenticated: true,
            ),
          ),
        ),
        catalogItemProvider('error').overrideWith((ref) async {
          throw Exception('Internal database details');
        }),
        tmdbMovieProvider('error').overrideWith((ref) async {
          throw Exception('TMDB connection details');
        }),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(buildTestApp(container));
    await tester.pumpAndSettle();
    container.read(appRouterProvider).go('/item/error');
    await tester.pumpAndSettle();

    expect(
      find.text('Unable to load item details. Please try again.'),
      findsOneWidget,
    );
    expect(find.textContaining('Internal database details'), findsNothing);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('Item errors show the safe CatalogFailure message', (
    tester,
  ) async {
    const safeMessage = 'The catalog service encountered an error.';
    final container = ProviderContainer(
      overrides: [
        profileProvider.overrideWith(
          () => _TestProfileController(
            () async => const ProfileState(
              profileName: 'Khaled',
              isAuthenticated: true,
            ),
          ),
        ),
        catalogItemProvider('failure').overrideWith((ref) async {
          throw const CatalogFailure.server(message: safeMessage);
        }),
        tmdbMovieProvider('failure').overrideWith((ref) async {
          throw const TmdbFailure.connectivity();
        }),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(buildTestApp(container));
    await tester.pumpAndSettle();
    container.read(appRouterProvider).go('/item/failure');
    await tester.pumpAndSettle();

    expect(find.text(safeMessage), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });
}
