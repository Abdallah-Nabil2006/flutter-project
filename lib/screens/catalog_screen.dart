import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  late final TextEditingController _searchController;
  late final ScrollController _scrollController;
  String? _localSearchError;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _scrollController = ScrollController()..addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(catalogControllerProvider.notifier).loadNextPage();
    }
  }

  void _handleSearch(String query) {
    final validationError = validateSearchQuery(query);
    setState(() {
      _localSearchError = validationError;
    });

    if (validationError == null) {
      ref.read(catalogControllerProvider.notifier).search(query);
    }
  }

  @override
  Widget build(BuildContext context) {
    const wideBreakpoint = 600.0;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isWide = screenWidth >= wideBreakpoint;

    final catalogAsync = ref.watch(catalogControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catalog'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search catalog...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _localSearchError = null;
                          });
                          ref
                              .read(catalogControllerProvider.notifier)
                              .search('');
                        },
                      )
                    : null,
                errorText: _localSearchError,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                filled: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              onChanged: (value) {
                setState(() {
                  _localSearchError = validateSearchQuery(value);
                });
                if (_localSearchError == null) {
                  ref.read(catalogControllerProvider.notifier).search(value);
                }
              },
              onSubmitted: _handleSearch,
              textInputAction: TextInputAction.search,
            ),
          ),
        ),
      ),
      body: catalogAsync.when(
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
          onRetry: () => ref.read(catalogControllerProvider.notifier).retry(),
          emptyMessage: '',
          child: const SizedBox.shrink(),
        ),
        data: (state) {
          final items = state.items;
          final isEmpty = items.isEmpty;

          return CatalogStateView(
            isLoading: false,
            isEmpty: isEmpty,
            error: null,
            onRetry: () => ref.read(catalogControllerProvider.notifier).retry(),
            emptyMessage: state.query.isNotEmpty
                ? 'No items found for "${state.query}".'
                : 'No catalog items available.',
            child: Column(
              children: [
                if (state.searchError != null)
                  Container(
                    width: double.infinity,
                    color: Theme.of(context).colorScheme.errorContainer,
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      state.searchError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      await ref
                          .read(catalogControllerProvider.notifier)
                          .retry();
                    },
                    child: isWide
                        ? GridView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.all(16),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: screenWidth >= 1200
                                      ? 4
                                      : screenWidth >= 900
                                      ? 3
                                      : 2,
                                  childAspectRatio: 0.75,
                                  crossAxisSpacing: 16,
                                  mainAxisSpacing: 16,
                                ),
                            itemCount:
                                items.length +
                                (state.hasMore || state.isLoadingMore ? 1 : 0),
                            itemBuilder: (context, index) {
                              if (index >= items.length) {
                                return _buildLoadingOrErrorMore(state);
                              }
                              return CatalogItemCard(item: items[index]);
                            },
                          )
                        : ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.all(16),
                            itemCount:
                                items.length +
                                (state.hasMore || state.isLoadingMore ? 1 : 0),
                            itemBuilder: (context, index) {
                              if (index >= items.length) {
                                return _buildLoadingOrErrorMore(state);
                              }
                              final item = items[index];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: SizedBox(
                                  height: 140,
                                  child: CatalogItemCard(item: item),
                                ),
                              );
                            },
                          ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildLoadingOrErrorMore(CatalogState state) {
    if (state.loadMoreError != null) {
      return Padding(
        padding: const EdgeInsets.all(16.0),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Failed to load more items.',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () {
                  ref.read(catalogControllerProvider.notifier).loadNextPage();
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    if (state.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.all(24.0),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return const SizedBox.shrink();
  }

  static void _emptyCallback() {}
}
