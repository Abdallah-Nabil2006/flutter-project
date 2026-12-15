import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/catalog_item.dart';
import '../providers/catalog_providers.dart';
import '../utils/validators.dart';
import '../widgets/catalog_item_card.dart';
import '../widgets/catalog_state_view.dart';

class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  String? _queryError;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_loadMoreWhenNearEnd);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController
      ..removeListener(_loadMoreWhenNearEnd)
      ..dispose();
    super.dispose();
  }

  void _loadMoreWhenNearEnd() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.extentAfter < 300) {
      ref.read(catalogControllerProvider.notifier).loadNextPage();
    }
  }

  Future<void> _search(String query) async {
    final error = validateSearchQuery(query);
    setState(() => _queryError = error);
    if (error == null) {
      await ref.read(catalogControllerProvider.notifier).search(query);
    }
  }

  Future<void> _refresh() =>
      ref.read(catalogControllerProvider.notifier).retry();

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(catalogControllerProvider);
    final catalogState = catalog.valueOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Catalog')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onChanged: (value) => _search(value),
                  onSubmitted: _search,
                  decoration: InputDecoration(
                    labelText: 'Search catalog',
                    hintText: 'Enter a product name',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _searchController.clear();
                              _search('');
                            },
                            icon: const Icon(Icons.clear),
                          ),
                    border: const OutlineInputBorder(),
                  ),
                ),
                if (_queryError != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        _queryError!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  ),
                if (catalogState?.searchError case final searchError?)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      searchError,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: catalog.when(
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
                error: error,
                onRetry: _refresh,
                child: const SizedBox.shrink(),
              ),
              data: (state) => CatalogStateView(
                isLoading: false,
                isEmpty: state.items.isEmpty,
                emptyMessage: _searchController.text.trim().isEmpty
                    ? 'No catalog items are available.'
                    : 'No items match your search.',
                child: RefreshIndicator(
                  onRefresh: _refresh,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth < 600) {
                        return ListView.builder(
                          controller: _scrollController,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(12),
                          itemCount: state.items.length,
                          itemBuilder: (context, index) {
                            return CatalogItemCard(
                              item: state.items[index],
                              compact: true,
                            );
                          },
                        );
                      }

                      final columns = constraints.maxWidth >= 1200
                          ? 4
                          : constraints.maxWidth >= 900
                          ? 3
                          : 2;
                      return GridView.builder(
                        controller: _scrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(16),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.78,
                        ),
                        itemCount: state.items.length,
                        itemBuilder: (context, index) => CatalogItemCard(
                          item: state.items[index],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          if (catalogState?.loadMoreError != null)
            MaterialBanner(
              content: const Text(
                'Unable to load more items. Please try again.',
              ),
              actions: [
                TextButton(
                  onPressed: () => ref
                      .read(catalogControllerProvider.notifier)
                      .loadNextPage(),
                  child: const Text('Retry'),
                ),
              ],
            )
          else if (catalogState?.isLoadingMore == true)
            const Padding(
              padding: EdgeInsets.all(8),
              child: CircularProgressIndicator(),
            ),
        ],
      ),
    );
  }
}
