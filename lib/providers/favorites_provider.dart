import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/preference_store.dart';
import 'profile_provider.dart';

/// Provides the favorites controller.
final favoritesProvider =
    AsyncNotifierProvider<FavoritesController, Set<String>>(
  FavoritesController.new,
);

/// Handles loading and updating favorite items.
class FavoritesController extends AsyncNotifier<Set<String>> {
  bool _isSaving = false;

  String? lastError;

  PreferenceStore get _store =>
      ref.read(preferenceStoreProvider);

  @override
  Future<Set<String>> build() async {
    final favoriteIds = await _store.loadFavoriteIds();

    return Set.unmodifiable(favoriteIds);
  }

  /// Checks whether an item is a favorite.
  bool isFavorite(String id) {
    return state.valueOrNull?.contains(id) ?? false;
  }

  /// Adds or removes an item from favorites.
  Future<void> toggleFavorite(String id) async {
    final current = state.valueOrNull;

    if (current == null || _isSaving || id.trim().isEmpty) {
      return;
    }

    _isSaving = true;
    lastError = null;

    final updatedFavorites = Set<String>.from(current);

    if (updatedFavorites.contains(id)) {
      updatedFavorites.remove(id);
    } else {
      updatedFavorites.add(id);
    }

    try {
      await _store.saveFavoriteIds(updatedFavorites);

      state = AsyncData(Set.unmodifiable(updatedFavorites));
    } catch (_) {
      lastError = 'Unable to update favorites. Please try again.';
    } finally {
      _isSaving = false;
    }
  }

  /// Reloads favorites from storage.
  Future<void> retry() async {
    if (_isSaving) return;

    state = const AsyncLoading();

    try {
      final favoriteIds = await _store.loadFavoriteIds();

      lastError = null;
      state = AsyncData(Set.unmodifiable(favoriteIds));
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }
}
