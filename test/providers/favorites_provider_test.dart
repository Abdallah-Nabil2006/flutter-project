import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_project/providers/favorites_provider.dart';
import 'package:flutter_project/providers/profile_provider.dart';
import 'package:flutter_project/services/preference_store.dart';

class FakePreferenceStore extends PreferenceStore {
  Set<String> favoriteIds = {};
  bool failLoading = false;
  bool failSaving = false;

  @override
  Future<Set<String>> loadFavoriteIds() async {
    if (failLoading) {
      throw Exception('Loading favorites failed');
    }
    return favoriteIds;
  }

  @override
  Future<void> saveFavoriteIds(Set<String> ids) async {
    if (failSaving) {
      throw Exception('Saving favorites failed');
    }
    favoriteIds = Set.from(ids);
  }
}

void main() {
  late FakePreferenceStore fakeStore;
  late ProviderContainer container;

  setUp(() {
    fakeStore = FakePreferenceStore();
    container = ProviderContainer(
      overrides: [
        preferenceStoreProvider.overrideWithValue(fakeStore),
      ],
    );
  });

  tearDown(() {
    container.dispose();
  });

  test('loads saved favorites successfully', () async {
    fakeStore.favoriteIds = {'item-1', 'item-2'};
    final result = await container.read(favoritesProvider.future);
    expect(result, {'item-1', 'item-2'});
  });

  test('returns empty set when there are no favorites', () async {
    final result = await container.read(favoritesProvider.future);
    expect(result, isEmpty);
  });

  test('adds an item to favorites', () async {
    await container.read(favoritesProvider.future);
    await container.read(favoritesProvider.notifier).toggleFavorite('item-1');

    expect(container.read(favoritesProvider).value, {'item-1'});
    expect(fakeStore.favoriteIds, {'item-1'});
  });

  test('removes an existing favorite', () async {
    fakeStore.favoriteIds = {'item-1', 'item-2'};
    await container.read(favoritesProvider.future);
    await container.read(favoritesProvider.notifier).toggleFavorite('item-1');

    expect(container.read(favoritesProvider).value, {'item-2'});
    expect(fakeStore.favoriteIds, {'item-2'});
  });

  test('does not duplicate favorite IDs', () async {
    fakeStore.favoriteIds = {'item-1'};
    await container.read(favoritesProvider.future);
    await container.read(favoritesProvider.notifier).toggleFavorite('item-2');

    expect(container.read(favoritesProvider).value!.length, 2);
  });

  test('preserves favorites and exposes error when saving fails', () async {
    fakeStore.favoriteIds = {'item-1'};
    await container.read(favoritesProvider.future);
    fakeStore.failSaving = true;

    await container.read(favoritesProvider.notifier).toggleFavorite('item-2');

    expect(container.read(favoritesProvider).value, {'item-1'});
    expect(
      container.read(favoritesSaveErrorProvider),
      'Unable to update favorites. Please try again.',
    );
  });

  test('clears save error after a successful save', () async {
    await container.read(favoritesProvider.future);
    fakeStore.failSaving = true;
    await container.read(favoritesProvider.notifier).toggleFavorite('item-1');

    expect(container.read(favoritesSaveErrorProvider), isNotNull);

    fakeStore.failSaving = false;
    await container.read(favoritesProvider.notifier).toggleFavorite('item-1');

    expect(container.read(favoritesSaveErrorProvider), isNull);
  });

  test('retries loading favorites after failure', () async {
    fakeStore.failLoading = true;

    await expectLater(
      container.read(favoritesProvider.future),
      throwsException,
    );

    fakeStore.failLoading = false;
    fakeStore.favoriteIds = {'item-1'};

    await container.read(favoritesProvider.notifier).retry();

    expect(container.read(favoritesProvider).value, {'item-1'});
  });
}