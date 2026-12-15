import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_project/core/theme/app_theme.dart';
import 'package:flutter_project/models/catalog_item.dart';
import 'package:flutter_project/models/catalog_page.dart';
import 'package:flutter_project/providers/catalog_providers.dart';
import 'package:flutter_project/providers/profile_provider.dart';
import 'package:flutter_project/screens/favorites_screen.dart';
import 'package:flutter_project/services/catalog_service.dart';
import 'package:flutter_project/services/preference_store.dart';

class FakeCatalogService extends CatalogService {
  final Map<String, CatalogItem> items = {};

  @override
  Future<CatalogItem> fetchItem(String id) async {
    return items[id] ??
        CatalogItem(id: id, title: 'Item $id', description: 'Desc');
  }

  @override
  Future<CatalogPage> fetchPage({required int page, String? query}) async {
    return const CatalogPage(items: [], page: 1, hasMore: false);
  }

  @override
  void dispose() {}
}

class FakePreferenceStore extends PreferenceStore {
  Set<String> favorites = {};
  bool failLoading = false;
  bool failSaving = false;

  @override
  Future<Set<String>> loadFavoriteIds() async {
    if (failLoading) {
      throw Exception('Failed to load favorites');
    }
    return favorites;
  }

  @override
  Future<void> saveFavoriteIds(Set<String> ids) async {
    if (failSaving) {
      throw Exception('Failed to save favorites');
    }
    favorites = Set.from(ids);
  }
}

void main() {
  late FakeCatalogService catalogService;
  late FakePreferenceStore preferenceStore;
  late ProviderContainer container;

  setUp(() {
    catalogService = FakeCatalogService();
    preferenceStore = FakePreferenceStore();
    container = ProviderContainer(
      overrides: [
        catalogServiceProvider.overrideWithValue(catalogService),
        preferenceStoreProvider.overrideWithValue(preferenceStore),
      ],
    );
  });

  tearDown(() {
    container.dispose();
  });

  Widget buildApp() {
    return UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: const FavoritesScreen(),
      ),
    );
  }

  testWidgets('displays clear empty state when no favorites exist', (
    tester,
  ) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(
      find.text(
        'No favorite items yet.\nTap the heart icon on any item to save it here.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('displays saved favorite items correctly', (tester) async {
    preferenceStore.favorites = {'1'};
    catalogService.items['1'] = const CatalogItem(
      id: '1',
      title: 'Favorite Product',
      description: 'Favorite Desc',
    );

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Favorite Product'), findsOneWidget);
  });

  testWidgets('toggling favorite removes item from list', (tester) async {
    preferenceStore.favorites = {'1'};
    catalogService.items['1'] = const CatalogItem(
      id: '1',
      title: 'Favorite Product',
      description: 'Favorite Desc',
    );

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Favorite Product'), findsOneWidget);

    // Tap favorite toggle button to remove
    await tester.tap(find.byType(IconButton));
    await tester.pumpAndSettle();

    expect(find.text('Favorite Product'), findsNothing);
    expect(
      find.text(
        'No favorite items yet.\nTap the heart icon on any item to save it here.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('handles loading error and retry in favorites screen', (
    tester,
  ) async {
    preferenceStore.failLoading = true;

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Retry'), findsOneWidget);

    preferenceStore.failLoading = false;
    preferenceStore.favorites = {'2'};
    catalogService.items['2'] = const CatalogItem(
      id: '2',
      title: 'Recovered Favorite',
      description: 'Desc',
    );

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Recovered Favorite'), findsOneWidget);
  });
}
