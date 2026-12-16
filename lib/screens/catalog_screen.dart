import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/tmdb_providers.dart';
import '../utils/validators.dart';
import '../widgets/catalog_state_view.dart';
import '../widgets/movie_card.dart';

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
      ref.read(tmdbControllerProvider.notifier).loadNextPage();
    }
  }

  Future<void> _search(String query) async {
    final error = validateSearchQuery(query);
    setState(() => _queryError = error);
    if (error == null) {
      await ref.read(tmdbControllerProvider.notifier).search(query);
    }
  }

  Future<void> _refresh() =>
      ref.read(tmdbControllerProvider.notifier).retry();

  @override
  Widget build(BuildContext context) {
    final tmdb = ref.watch(tmdbControllerProvider);
    final tmdbState = tmdb.valueOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Movies')),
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
                    labelText: 'Search movies',
                    hintText: 'Enter a movie title',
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
                if (tmdbState?.searchError case final searchError?)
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
            child: tmdb.when(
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
                    ? 'No movies are available.'
                    : 'No movies match your search.',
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
                            return MovieCard(
                              movie: state.items[index],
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
                          childAspectRatio: 0.68,
                        ),
                        itemCount: state.items.length,
                        itemBuilder: (context, index) => MovieCard(
                          movie: state.items[index],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          if (tmdbState?.loadMoreError != null)
            MaterialBanner(
              content: const Text(
                'Unable to load more movies. Please try again.',
              ),
              actions: [
                TextButton(
                  onPressed: () => ref
                      .read(tmdbControllerProvider.notifier)
                      .loadNextPage(),
                  child: const Text('Retry'),
                ),
              ],
            )
          else if (tmdbState?.isLoadingMore == true)
            const Padding(
              padding: EdgeInsets.all(8),
              child: CircularProgressIndicator(),
            ),
        ],
      ),
    );
  }
}
