import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/movie.dart';
import '../providers/catalog_providers.dart';
import '../providers/favorites_provider.dart';
import '../providers/tmdb_providers.dart';
import '../services/tmdb_service.dart';
import '../widgets/catalog_state_view.dart';
import '../widgets/movie_card.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(favoritesProvider);
    final saveError = ref.watch(favoritesSaveErrorProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Favorites')),
      body: Column(
        children: [
          if (saveError != null)
            MaterialBanner(
              content: Text(saveError),
              leading: const Icon(Icons.warning_amber_outlined),
              actions: [
                TextButton(
                  onPressed: () => ref
                      .read(favoritesSaveErrorProvider.notifier)
                      .state = null,
                  child: const Text('Dismiss'),
                ),
              ],
            ),
          Expanded(
            child: favorites.when(
              loading: () => const CatalogStateView(
                isLoading: true,
                isEmpty: false,
                emptyMessage: '',
                child: SizedBox.shrink(),
              ),
              error: (error, _) => CatalogStateView(
                isLoading: false,
                isEmpty: false,
                emptyMessage: '',
                error: error is TmdbFailure
                    ? error
                    : 'Unable to load favorites. Please try again.',
                onRetry: () =>
                    ref.read(favoritesProvider.notifier).retry(),
                child: const SizedBox.shrink(),
              ),
              data: (ids) => CatalogStateView(
                isLoading: false,
                isEmpty: ids.isEmpty,
                emptyMessage: 'You have not saved any favorites yet.',
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth < 600) {
                      return ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: ids.length,
                        itemBuilder: (context, index) => _FavoriteItem(
                          itemId: ids.elementAt(index),
                          compact: true,
                        ),
                      );
                    }

                    final columns = constraints.maxWidth >= 1200
                        ? 4
                        : constraints.maxWidth >= 900
                        ? 3
                        : 2;
                    return GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.68,
                      ),
                      itemCount: ids.length,
                      itemBuilder: (context, index) => _FavoriteItem(
                        itemId: ids.elementAt(index),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FavoriteItem extends ConsumerWidget {
  const _FavoriteItem({required this.itemId, this.compact = false});

  final String itemId;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final movieAsync = ref.watch(tmdbMovieProvider(itemId));

    return movieAsync.when(
      loading: () => const Card(
        child: SizedBox(
          height: 110,
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (error, _) {
        // Fallback to catalogItemProvider if movie fails
        final catalogItemAsync = ref.watch(catalogItemProvider(itemId));
        return catalogItemAsync.when(
          loading: () => const Card(
            child: SizedBox(
              height: 110,
              child: Center(child: CircularProgressIndicator()),
            ),
          ),
          error: (err, _) => Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(Icons.broken_image_outlined),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          error is TmdbFailure
                              ? error.message
                              : 'Unable to load this favorite.',
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                        TextButton(
                          onPressed: () {
                            ref.invalidate(tmdbMovieProvider(itemId));
                            ref.invalidate(catalogItemProvider(itemId));
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Remove from favorites',
                    onPressed: () => ref
                        .read(favoritesProvider.notifier)
                        .toggleFavorite(itemId),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
            ),
          ),
          data: (catalogItem) => compact
              ? Row(
                  children: [
                    Expanded(
                      child: MovieCard(
                        movie: Movie.fromCatalogItem(catalogItem),
                        compact: true,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove from favorites',
                      onPressed: () => ref
                          .read(favoritesProvider.notifier)
                          .toggleFavorite(itemId),
                      icon: const Icon(Icons.favorite),
                    ),
                  ],
                )
              : Stack(
                  children: [
                    MovieCard(movie: Movie.fromCatalogItem(catalogItem)),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Material(
                        color: Theme.of(context).colorScheme.surface,
                        shape: const CircleBorder(),
                        child: IconButton(
                          tooltip: 'Remove from favorites',
                          onPressed: () => ref
                              .read(favoritesProvider.notifier)
                              .toggleFavorite(itemId),
                          icon: const Icon(Icons.favorite),
                        ),
                      ),
                    ),
                  ],
                ),
        );
      },
      data: (movie) => compact
          ? Row(
              children: [
                Expanded(
                  child: MovieCard(movie: movie, compact: true),
                ),
                IconButton(
                  tooltip: 'Remove from favorites',
                  onPressed: () => ref
                      .read(favoritesProvider.notifier)
                      .toggleFavorite(itemId),
                  icon: const Icon(Icons.favorite),
                ),
              ],
            )
          : Stack(
              children: [
                MovieCard(movie: movie),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Material(
                    color: Theme.of(context).colorScheme.surface,
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: 'Remove from favorites',
                      onPressed: () => ref
                          .read(favoritesProvider.notifier)
                          .toggleFavorite(itemId),
                      icon: const Icon(Icons.favorite),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
