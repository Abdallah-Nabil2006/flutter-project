import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_config.dart';
import '../models/catalog_item.dart';
import '../providers/catalog_providers.dart';
import '../providers/favorites_provider.dart';
import '../services/catalog_service.dart';

class ItemDetailsScreen extends ConsumerWidget {
  const ItemDetailsScreen({
    super.key,
    required this.itemId,
    this.initialItem,
  });

  final String itemId;
  final CatalogItem? initialItem;

  String _friendlyErrorMessage(Object error) {
    if (error is CatalogFailure) {
      return error.message;
    }
    return 'Unable to load item details. Please try again.';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (initialItem != null) {
      return _buildContent(context, ref, initialItem!);
    }

    final itemAsync = ref.watch(catalogItemProvider(itemId));
    return itemAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Item Details')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (err, _) => Scaffold(
        appBar: AppBar(title: const Text('Item Details')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 48,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(height: 16),
                Text(
                  _friendlyErrorMessage(err),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => ref.invalidate(catalogItemProvider(itemId)),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (item) => _buildContent(context, ref, item),
    );
  }

  Widget _buildContent(BuildContext context, WidgetRef ref, CatalogItem item) {
    final isFavorite = ref.watch(
      favoritesProvider.select(
        (favs) => favs.valueOrNull?.contains(item.id) ?? false,
      ),
    );

    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(item.title),
        actions: [
          IconButton(
            icon: Icon(
              isFavorite ? Icons.favorite : Icons.favorite_border,
              color: isFavorite ? theme.colorScheme.error : null,
            ),
            tooltip: isFavorite ? 'Remove from favorites' : 'Add to favorites',
            onPressed: () {
              ref.read(favoritesProvider.notifier).toggleFavorite(item.id);
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 260,
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
              ),
              child: item.imageUrl != null
                  ? Image.network(
                      item.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Image.asset(
                          AppConfig.placeholderAssetPath,
                          fit: BoxFit.cover,
                        );
                      },
                    )
                  : Image.asset(
                      AppConfig.placeholderAssetPath,
                      fit: BoxFit.cover,
                    ),
            ),
            const SizedBox(height: 20),
            if (item.category != null && item.category!.isNotEmpty) ...[
              Chip(
                label: Text(
                  item.category!.toUpperCase(),
                  style: TextStyle(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                backgroundColor:
                    theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
              ),
              const SizedBox(height: 12),
            ],
            Text(
              item.title,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              item.description.isNotEmpty
                  ? item.description
                  : 'No detailed description available for this product.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
