import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_project/core/theme/app_theme.dart';
import 'package:flutter_project/models/catalog_item.dart';
import 'package:flutter_project/models/catalog_page.dart';
import 'package:flutter_project/providers/catalog_providers.dart';
import 'package:flutter_project/providers/favorites_provider.dart';
import 'package:flutter_project/providers/profile_provider.dart';
import 'package:flutter_project/screens/item_details_screen.dart';
import 'package:flutter_project/services/catalog_service.dart';
import 'package:flutter_project/services/preference_store.dart';

class FakeCatalogService extends CatalogService {
  final Map<String, CatalogItem> items = {};
  bool failFetch = false;

  @override
  Future<CatalogItem> fetchItem(String id) async {
    if (failFetch) {
      throw const CatalogFailure.server(statusCode: 404);
    }
    final item = items[id];
    if (item == null) {
      throw const CatalogFailure.server(statusCode: 404);
    }
    return item;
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
  @override
  Future<Set<String>> loadFavoriteIds() async => favorites;
  @override
  Future<void> saveFavoriteIds(Set<String> ids) async {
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

  Widget buildApp({required String itemId, CatalogItem? initialItem}) {
    return UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: ItemDetailsScreen(itemId: itemId, initialItem: initialItem),
      ),
    );
  }

  testWidgets('renders details using initialItem extra', (tester) async {
    const item = CatalogItem(
      id: '1',
      title: 'Extra Product',
      description: 'Extra Description',
      category: 'electronics',
    );

    await tester.pumpWidget(buildApp(itemId: '1', initialItem: item));
    await tester.pumpAndSettle();

    expect(find.text('Extra Product'), findsWidgets);
    expect(find.text('Extra Description'), findsOneWidget);
    expect(find.text('ELECTRONICS'), findsOneWidget);
  });

  testWidgets(
    'resolves details using ID-only fallback when initialItem is null',
    (tester) async {
      catalogService.items['1'] = const CatalogItem(
        id: '1',
        title: 'Fetched Product',
        description: 'Fetched Description',
      );

      await tester.pumpWidget(buildApp(itemId: '1'));
      await tester.pump(); // trigger future provider
      await tester.pumpAndSettle();

      expect(find.text('Fetched Product'), findsWidgets);
      expect(find.text('Fetched Description'), findsOneWidget);
    },
  );

  testWidgets('handles fetch error and retry for ID-only fallback', (
    tester,
  ) async {
    catalogService.failFetch = true;

    await tester.pumpWidget(buildApp(itemId: '1'));
    await tester.pumpAndSettle();

    expect(find.text('Retry'), findsOneWidget);

    catalogService.failFetch = false;
    catalogService.items['1'] = const CatalogItem(
      id: '1',
      title: 'Recovered Product',
      description: 'Recovered Description',
    );

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Recovered Product'), findsWidgets);
  });

  testWidgets('toggles favorite from item details screen', (tester) async {
    const item = CatalogItem(id: '1', title: 'Product 1', description: 'Desc');

    await tester.pumpWidget(buildApp(itemId: '1', initialItem: item));
    await tester.pumpAndSettle();

    // Tap favorite icon button
    await tester.tap(find.byType(IconButton));
    await tester.pumpAndSettle();

    final favorites = container.read(favoritesProvider).valueOrNull;
    expect(favorites, contains('1'));
  });
}
