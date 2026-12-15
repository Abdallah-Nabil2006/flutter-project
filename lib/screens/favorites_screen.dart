import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/catalog_providers.dart';
import '../providers/favorites_provider.dart';
import '../widgets/catalog_item_card.dart';
import '../widgets/catalog_state_view.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoritesAsync = ref.watch(favoritesProvider);
    final saveError = ref.watch(favoritesSaveErrorProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Favorites')),
      body: Column(
        children: [
          if (saveError != null)
            Container(
              width: double.infinity,
              color: Theme.of(context).colorScheme.errorContainer,
              padding: const EdgeInsets.all(8),
              child: Text(
                saveError,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          Expanded(
            child: favoritesAsync.when(
              loading: () => const CatalogStateView(
                isLoading: true,
                isEmpty: false,
                error: null,
                onRetry: _emptyCallback,
                emptyMessage: '',
                child: SizedBox.shrink(),
              ),
              error: (error, stackTrace) => CatalogStateView(
                isLoading: false,
                isEmpty: false,
                error: error,
                onRetry: () => ref.read(favoritesProvider.notifier).retry(),
                emptyMessage: '',
                child: const SizedBox.shrink(),
              ),
              data: (favoriteIds) {
                final isEmpty = favoriteIds.isEmpty;

                return CatalogStateView(
                  isLoading: false,
                  isEmpty: isEmpty,
                  error: null,
                  onRetry: () => ref.read(favoritesProvider.notifier).retry(),
                  emptyMessage:
                      'No favorite items yet.\nTap the heart icon on any item to save it here.',
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: favoriteIds.length,
                    itemBuilder: (context, index) {
                      final itemId = favoriteIds.elementAt(index);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: SizedBox(
                          height: 140,
                          child: _FavoriteItemCard(itemId: itemId),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  static void _emptyCallback() {}
}

class _FavoriteItemCard extends ConsumerWidget {
  const _FavoriteItemCard({required this.itemId});

  final String itemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemAsync = ref.watch(catalogItemProvider(itemId));

    return itemAsync.when(
      loading: () => const Card(
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) => Card(
        child: ListTile(
          leading: const Icon(Icons.error_outline),
          title: Text('Item #$itemId'),
          subtitle: const Text('Failed to load details'),
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () {
              ref.read(favoritesProvider.notifier).toggleFavorite(itemId);
            },
          ),
        ),
      ),
      data: (item) => CatalogItemCard(item: item),
    );
  }
}
