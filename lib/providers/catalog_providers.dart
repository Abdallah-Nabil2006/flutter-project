import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/catalog_item.dart';
import '../models/catalog_page.dart';
import '../services/catalog_service.dart';
import '../utils/validators.dart';

/// Provides the catalog service.
/// This provider can be overridden during testing.
final catalogServiceProvider = Provider<CatalogService>((ref) {
  final service = CatalogService();

  ref.onDispose(service.dispose);

  return service;
});

/// Provides a single catalog item by its ID.
final catalogItemProvider =
    FutureProvider.family<CatalogItem, String>((ref, id) {
  final service = ref.watch(catalogServiceProvider);

  return service.fetchItem(id);
});

/// Main catalog controller provider.
final catalogControllerProvider =
    AsyncNotifierProvider<CatalogController, CatalogState>(
  CatalogController.new,
);

/// Immutable state for catalog search and pagination.
class CatalogState {
  const CatalogState({
    this.items = const [],
    this.page = 1,
    this.hasMore = true,
    this.query = '',
    this.isLoadingMore = false,
    this.loadMoreError,
    this.searchError,
  });

  final List<CatalogItem> items;
  final int page;
  final bool hasMore;
  final String query;
  final bool isLoadingMore;
  final String? loadMoreError;
  final String? searchError;

  CatalogState copyWith({
    List<CatalogItem>? items,
    int? page,
    bool? hasMore,
    String? query,
    bool? isLoadingMore,
    Object? loadMoreError = _unset,
    Object? searchError = _unset,
  }) {
    return CatalogState(
      items: items ?? this.items,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      query: query ?? this.query,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreError: identical(loadMoreError, _unset)
          ? this.loadMoreError
          : loadMoreError as String?,
      searchError: identical(searchError, _unset)
          ? this.searchError
          : searchError as String?,
    );
  }

  static const Object _unset = Object();
}

/// Handles catalog loading, searching and pagination.
class CatalogController extends AsyncNotifier<CatalogState> {
  int _requestId = 0;
  bool _isLoadingMore = false;

  CatalogService get _service =>
      ref.read(catalogServiceProvider);

  @override
  Future<CatalogState> build() async {
    final result = await _service.fetchPage(page: 1);

    return CatalogState(
      items: List.unmodifiable(result.items),
      page: result.page,
      hasMore: result.hasMore,
    );
  }

  /// Searches the catalog using a validated query.
  Future<void> search(String query) async {
    final validationError = validateSearchQuery(query);

    if (validationError != null) {
      final current = state.valueOrNull;

      if (current != null) {
        state = AsyncData(
          current.copyWith(searchError: validationError),
        );
      }

      return;
    }

    final trimmedQuery = query.trim();
    final requestId = ++_requestId;

    _isLoadingMore = false;

    state = const AsyncLoading();

    try {
      final result = await _service.fetchPage(
        page: 1,
        query: trimmedQuery.isEmpty ? null : trimmedQuery,
      );

      if (requestId != _requestId) return;

      state = AsyncData(
        CatalogState(
          items: List.unmodifiable(result.items),
          page: result.page,
          hasMore: result.hasMore,
          query: trimmedQuery,
        ),
      );
    } catch (error, stackTrace) {
      if (requestId != _requestId) return;

      state = AsyncError(error, stackTrace);
    }
  }

  /// Loads the next page without duplicating existing items.
  Future<void> loadNextPage() async {
    final current = state.valueOrNull;

    if (current == null ||
        !current.hasMore ||
        _isLoadingMore) {
      return;
    }

    _isLoadingMore = true;

    final requestId = _requestId;

    state = AsyncData(
      current.copyWith(
        isLoadingMore: true,
        loadMoreError: null,
      ),
    );

    try {
      final nextPage = current.page + 1;

      final result = await _service.fetchPage(
        page: nextPage,
        query: current.query.isEmpty ? null : current.query,
      );

      if (requestId != _requestId) return;

      final latest = state.valueOrNull;

      if (latest == null) return;

      final existingIds = latest.items
          .map((item) => item.id)
          .toSet();

      final newItems = result.items.where(
        (item) => existingIds.add(item.id),
      );

      state = AsyncData(
        latest.copyWith(
          items: List.unmodifiable([
            ...latest.items,
            ...newItems,
          ]),
          page: result.page,
          hasMore: result.hasMore,
          isLoadingMore: false,
          loadMoreError: null,
        ),
      );
    } catch (error) {
      if (requestId != _requestId) return;

      final latest = state.valueOrNull;

      if (latest != null) {
        state = AsyncData(
          latest.copyWith(
            isLoadingMore: false,
            loadMoreError: error.toString(),
          ),
        );
      }
    } finally {
      if (requestId == _requestId) {
        _isLoadingMore = false;
      }
    }
  }

  /// Retries the failed operation.
  Future<void> retry() async {
    final current = state.valueOrNull;

    if (current?.loadMoreError != null) {
      await loadNextPage();
    } else {
      await search(current?.query ?? '');
    }
  }
}