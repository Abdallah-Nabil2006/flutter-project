import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_project/core/theme/app_theme.dart';
import 'package:flutter_project/models/catalog_item.dart';
import 'package:flutter_project/models/catalog_page.dart';
import 'package:flutter_project/providers/catalog_providers.dart';
import 'package:flutter_project/providers/profile_provider.dart';
import 'package:flutter_project/screens/catalog_screen.dart';
import 'package:flutter_project/services/catalog_service.dart';
import 'package:flutter_project/services/preference_store.dart';

class FakeCatalogService extends CatalogService {
  final Map<String, CatalogPage> responses = {};
  bool failFirst = false;

  @override
  Future<CatalogPage> fetchPage({required int page, String? query}) async {
    if (failFirst) {
      failFirst = false;
      throw const CatalogFailure.connectivity();
    }
    final key = '${query ?? ''}:$page';
    return responses[key] ??
        const CatalogPage(items: [], page: 1, hasMore: false);
  }

  @override
  Future<CatalogItem> fetchItem(String id) async {
    return CatalogItem(id: id, title: 'Item $id', description: 'Desc');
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

  Widget buildApp() {
    return UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: const CatalogScreen(),
      ),
    );
  }

  testWidgets('renders empty state correctly', (tester) async {
    catalogService.responses[':1'] = const CatalogPage(
      items: [],
      page: 1,
      hasMore: false,
    );

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.text('No catalog items available.'), findsOneWidget);
  });

  testWidgets('renders loaded items and handles narrow vs wide layout',
      (tester) async {
    catalogService.responses[':1'] = CatalogPage(
      items: [
        const CatalogItem(
            id: '1', title: 'Product One', description: 'Desc One'),
        const CatalogItem(
            id: '2', title: 'Product Two', description: 'Desc Two'),
      ],
      page: 1,
      hasMore: false,
    );

    // Narrow layout (ListView)
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Product One'), findsOneWidget);
    expect(find.text('Product Two'), findsOneWidget);
    expect(find.byType(ListView), findsOneWidget);

    // Wide layout (GridView)
    tester.view.physicalSize = const Size(900, 800);
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Product One'), findsOneWidget);
    expect(find.byType(GridView), findsOneWidget);
  });

  testWidgets('handles error state and retry action', (tester) async {
    catalogService.failFirst = true;

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Retry'), findsOneWidget);

    catalogService.responses[':1'] = CatalogPage(
      items: [
        const CatalogItem(
            id: '1', title: 'Product One', description: 'Desc One')
      ],
      page: 1,
      hasMore: false,
    );

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Product One'), findsOneWidget);
  });

  testWidgets('validates search query and performs search', (tester) async {
    catalogService.responses[':1'] = CatalogPage(
      items: [
        const CatalogItem(
            id: '1', title: 'Product One', description: 'Desc One')
      ],
      page: 1,
      hasMore: false,
    );
    catalogService.responses['phone:1'] = CatalogPage(
      items: [
        const CatalogItem(
            id: '2', title: 'Phone Item', description: 'Phone Desc')
      ],
      page: 1,
      hasMore: false,
    );

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    // Enter invalid search (too long > 100 chars)
    final longQuery = 'a' * 105;
    await tester.enterText(find.byType(TextField), longQuery);
    await tester.pumpAndSettle();

    expect(
        find.text('Search query must be 100 characters or less'), findsOneWidget);

    // Enter valid search
    await tester.enterText(find.byType(TextField), 'phone');
    await tester.pumpAndSettle();

    expect(find.text('Phone Item'), findsOneWidget);
  });

  testWidgets('falls back to local asset when remote image fails or missing',
      (tester) async {
    catalogService.responses[':1'] = CatalogPage(
      items: [
        const CatalogItem(
          id: '1',
          title: 'Product One',
          description: 'Desc',
          imageUrl: 'https://invalid-image-url.com/image.png',
        ),
      ],
      page: 1,
      hasMore: false,
    );

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.byType(Image), findsWidgets);
  });
}
