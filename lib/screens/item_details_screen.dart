import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_config.dart';
import '../models/catalog_item.dart';
import '../models/movie.dart';
import '../providers/catalog_providers.dart';
import '../providers/favorites_provider.dart';
import '../providers/tmdb_providers.dart';
import '../services/catalog_service.dart';
import '../services/tmdb_service.dart';
import '../widgets/catalog_state_view.dart';

class ItemDetailsScreen extends ConsumerWidget {
  const ItemDetailsScreen({
    super.key,
    required this.itemId,
    this.initialItem,
    this.initialMovie,
  });

  final String itemId;
  final CatalogItem? initialItem;
  final Movie? initialMovie;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (initialMovie != null) {
      return _buildMovieContent(context, ref, initialMovie!);
    }
    if (initialItem != null) {
      return _buildCatalogContent(context, ref, initialItem!);
    }

    final movieAsync = ref.watch(tmdbMovieProvider(itemId));
    return movieAsync.when(
      data: (movie) => _buildMovieContent(context, ref, movie),
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Details')),
        body: const CatalogStateView(
          isLoading: true,
          isEmpty: false,
          emptyMessage: '',
          child: SizedBox.shrink(),
        ),
      ),
      error: (error, _) {
        final itemAsync = ref.watch(catalogItemProvider(itemId));
        return itemAsync.when(
          data: (item) => _buildCatalogContent(context, ref, item),
          loading: () => Scaffold(
            appBar: AppBar(title: const Text('Details')),
            body: const CatalogStateView(
              isLoading: true,
              isEmpty: false,
              emptyMessage: '',
              child: SizedBox.shrink(),
            ),
          ),
          error: (err, _) {
            final visibleError = switch (err) {
              CatalogFailure() || TmdbFailure() => err,
              _ => 'Unable to load item details. Please try again.',
            };
            return Scaffold(
              appBar: AppBar(title: const Text('Details')),
              body: CatalogStateView(
                isLoading: false,
                isEmpty: false,
                emptyMessage: '',
                error: visibleError,
                onRetry: () {
                  ref.invalidate(tmdbMovieProvider(itemId));
                  ref.invalidate(catalogItemProvider(itemId));
                },
                child: const SizedBox.shrink(),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMovieContent(BuildContext context, WidgetRef ref, Movie movie) {
    final favorites = ref.watch(favoritesProvider);
    final isFavorite = favorites.valueOrNull?.contains(movie.id) ?? false;
    final theme = Theme.of(context);
    final imageUrl = movie.imageUrl;
    final category = movie.category;
    final imageHeight = (MediaQuery.sizeOf(context).height * 0.28)
        .clamp(140.0, 220.0)
        .toDouble();
    final toggleFavorite = favorites.hasValue
        ? () => ref.read(favoritesProvider.notifier).toggleFavorite(movie.id)
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(movie.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: isFavorite ? 'Remove from favorites' : 'Add to favorites',
            onPressed: toggleFavorite,
            icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: imageHeight,
              child: imageUrl == null || imageUrl.isEmpty
                  ? Image.asset(
                      AppConfig.placeholderAssetPath,
                      fit: BoxFit.cover,
                    )
                  : Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Image.asset(
                        AppConfig.placeholderAssetPath,
                        fit: BoxFit.cover,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Text(movie.title, style: theme.textTheme.headlineSmall),
          if (movie.rating != null ||
              movie.releaseDate?.isNotEmpty == true) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                if (movie.rating != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.star,
                        size: 20,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'TMDB score: ${movie.rating!.toStringAsFixed(1)} / 10',
                        style: theme.textTheme.titleSmall,
                      ),
                    ],
                  ),
                if (movie.releaseDate?.isNotEmpty == true)
                  Text(
                    'Release date: ${movie.releaseDate}',
                    style: theme.textTheme.bodyMedium,
                  ),
              ],
            ),
          ],
          if (category != null) ...[
            const SizedBox(height: 4),
            Chip(
              avatar: const Icon(Icons.category_outlined, size: 18),
              label: Text(
                category,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          const SizedBox(height: 4),
          FilledButton.icon(
            onPressed: toggleFavorite,
            icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border),
            label: Text(
              isFavorite ? 'Remove from favorites' : 'Add to favorites',
            ),
          ),
          const SizedBox(height: 8),
          Text('Overview', style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(
            movie.overview.isEmpty ? 'No overview available.' : movie.overview,
            style: theme.textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }

  Widget _buildCatalogContent(
    BuildContext context,
    WidgetRef ref,
    CatalogItem item,
  ) {
    final favorites = ref.watch(favoritesProvider);
    final isFavorite = favorites.valueOrNull?.contains(item.id) ?? false;
    final theme = Theme.of(context);
    final imageUrl = item.imageUrl;
    final category = item.category;
    final imageHeight = (MediaQuery.sizeOf(context).height * 0.28)
        .clamp(140.0, 220.0)
        .toDouble();
    final toggleFavorite = favorites.hasValue
        ? () => ref.read(favoritesProvider.notifier).toggleFavorite(item.id)
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: isFavorite ? 'Remove from favorites' : 'Add to favorites',
            onPressed: toggleFavorite,
            icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: imageHeight,
              child: imageUrl == null || imageUrl.isEmpty
                  ? Image.asset(
                      AppConfig.placeholderAssetPath,
                      fit: BoxFit.cover,
                    )
                  : Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Image.asset(
                        AppConfig.placeholderAssetPath,
                        fit: BoxFit.cover,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Text(item.title, style: theme.textTheme.headlineSmall),
          if (category != null) ...[
            const SizedBox(height: 4),
            Chip(
              avatar: const Icon(Icons.category_outlined, size: 18),
              label: Text(
                category,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          const SizedBox(height: 4),
          FilledButton.icon(
            onPressed: toggleFavorite,
            icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border),
            label: Text(
              isFavorite ? 'Remove from favorites' : 'Add to favorites',
            ),
          ),
          const SizedBox(height: 8),
          Text('Description', style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(item.description, style: theme.textTheme.bodyLarge),
        ],
      ),
    );
  }
}
