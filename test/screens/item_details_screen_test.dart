import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_project/models/catalog_item.dart';
import 'package:flutter_project/providers/catalog_providers.dart';
import 'package:flutter_project/providers/favorites_provider.dart';
import 'package:flutter_project/providers/profile_provider.dart';
import 'package:flutter_project/screens/item_details_screen.dart';
import 'package:flutter_project/services/preference_store.dart';

const _item = CatalogItem(
  id: '42',
  title: 'Test item',
  description: 'Full item description',
  category: 'books',
);

class _FakePreferenceStore extends PreferenceStore {
  Set<String> favoriteIds = {};

  @override
  Future<Set<String>> loadFavoriteIds() async => favoriteIds;

  @override
  Future<void> saveFavoriteIds(Set<String> ids) async {
    favoriteIds = Set<String>.from(ids);
  }
}

void main() {
  Future<ProviderContainer> pumpDetails(
    WidgetTester tester, {
    required String itemId,
    CatalogItem? initialItem,
    List<Override> overrides = const [],
    _FakePreferenceStore? preferenceStore,
  }) async {
    final container = ProviderContainer(
      overrides: [
        ...overrides,
        preferenceStoreProvider.overrideWithValue(
          preferenceStore ?? _FakePreferenceStore(),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: ItemDetailsScreen(itemId: itemId, initialItem: initialItem),
        ),
      ),
    );
    return container;
  }

  testWidgets('loads an ID-only route and shows a retryable failure', (
    tester,
  ) async {
    var attempts = 0;
    final container = await pumpDetails(
      tester,
      itemId: '42',
      overrides: [
        catalogItemProvider('42').overrideWith((ref) async {
          attempts++;
          if (attempts == 1) throw Exception('private service detail');
          return _item;
        }),
      ],
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Unable to load item details. Please try again.'),
      findsOneWidget,
    );
    expect(find.textContaining('private service detail'), findsNothing);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Test item'), findsWidgets);
    expect(attempts, 2);
    expect(container.read(catalogItemProvider('42')).valueOrNull, _item);
  });

  testWidgets('shows loading while resolving an ID-only item', (tester) async {
    final gate = Completer<CatalogItem>();
    await pumpDetails(
      tester,
      itemId: '42',
      overrides: [
        catalogItemProvider('42').overrideWith((ref) => gate.future),
      ],
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    gate.complete(_item);
    await tester.pumpAndSettle();
    expect(find.text('Test item'), findsWidgets);
  });

  testWidgets(
    'uses the supplied route item and toggles persisted favorite state',
    (tester) async {
      final preferenceStore = _FakePreferenceStore();
      final container = await pumpDetails(
        tester,
        itemId: '42',
        initialItem: _item,
        preferenceStore: preferenceStore,
      );
      await tester.pumpAndSettle();

      expect(find.text('books'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Image && widget.image is AssetImage,
        ),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Add to favorites'));
      await tester.pumpAndSettle();
      expect(container.read(favoritesProvider).value, {'42'});
      expect(preferenceStore.favoriteIds, {'42'});
      expect(find.byTooltip('Remove from favorites'), findsOneWidget);

      await pumpDetails(
        tester,
        itemId: '42',
        initialItem: _item,
        preferenceStore: preferenceStore,
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Remove from favorites'), findsOneWidget);
    },
  );
}
