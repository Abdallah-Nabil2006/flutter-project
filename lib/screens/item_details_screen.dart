import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_config.dart';
import '../models/catalog_item.dart';
import '../providers/catalog_providers.dart';
import '../providers/favorites_provider.dart';
import '../widgets/catalog_state_view.dart';

class ItemDetailsScreen extends ConsumerWidget {
  const ItemDetailsScreen({
    super.key,
    required this.itemId,
    this.initialItem,
  });

  final String itemId;
  final CatalogItem? initialItem;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (initialItem != null) {
      return _buildContent(context, ref, initialItem!);
    }

    final itemAsync = ref.watch(catalogItemProvider(itemId));
    return itemAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Item Details')),
        body: const CatalogStateView(
          isLoading: true,
          isEmpty: false,
          emptyMessage: '',
          child: SizedBox.shrink(),
        ),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(title: const Text('Item Details')),
        body: CatalogStateView(
          isLoading: false,
          isEmpty: false,
          emptyMessage: '',
          error: error,
          onRetry: () => ref.invalidate(catalogItemProvider(itemId)),
          child: const SizedBox.shrink(),
        ),
      ),
      data: (item) => _buildContent(context, ref, item),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    CatalogItem item,
  ) {
    final favorites = ref.watch(favoritesProvider);
    final isFavorite = favorites.valueOrNull?.contains(item.id) ?? false;
    final theme = Theme.of(context);
    final imageUrl = item.imageUrl;
    final category = item.category;

    return Scaffold(
      appBar: AppBar(
        title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: isFavorite ? 'Remove from favorites' : 'Add to favorites',
            onPressed: !favorites.hasValue
                ? null
                : () => ref
                    .read(favoritesProvider.notifier)
                    .toggleFavorite(item.id),
            icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(
              aspectRatio: 16 / 10,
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
          const SizedBox(height: 20),
          Text(item.title, style: theme.textTheme.headlineSmall),
          if (category != null) ...[
            const SizedBox(height: 8),
            Chip(
              avatar: const Icon(Icons.category_outlined, size: 18),
              label: Text(
                category,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text('Description', style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(item.description, style: theme.textTheme.bodyLarge),
        ],
      ),
    );
  }
}
