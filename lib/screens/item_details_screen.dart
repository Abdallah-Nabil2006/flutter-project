import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/catalog_item.dart';
import '../providers/catalog_providers.dart';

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
      return _buildContent(context, initialItem!);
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Error loading item: $err'),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => ref.invalidate(catalogItemProvider(itemId)),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (item) => _buildContent(context, item),
    );
  }

  Widget _buildContent(BuildContext context, CatalogItem item) {
    return Scaffold(
      appBar: AppBar(title: Text(item.title)),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.title,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(item.description),
          ],
        ),
      ),
    );
  }
}
