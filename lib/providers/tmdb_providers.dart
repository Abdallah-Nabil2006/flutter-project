import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/movie.dart';
import '../services/tmdb_service.dart';
import '../utils/validators.dart';

final tmdbServiceProvider = Provider<TmdbService>((ref) {
  final service = TmdbService();
  ref.onDispose(service.dispose);
  return service;
});

final tmdbMovieProvider = FutureProvider.family<Movie, String>((ref, id) {
  final service = ref.watch(tmdbServiceProvider);
  return service.fetchMovieDetails(id);
});

final tmdbControllerProvider =
    AsyncNotifierProvider<TmdbController, TmdbState>(
  TmdbController.new,
);

class TmdbState {
  const TmdbState({
    this.items = const [],
    this.page = 1,
    this.hasMore = true,
    this.query = '',
    this.isLoadingMore = false,
    this.loadMoreError,
    this.searchError,
  });

  final List<Movie> items;
  final int page;
  final bool hasMore;
  final String query;
  final bool isLoadingMore;
  final String? loadMoreError;
  final String? searchError;

  TmdbState copyWith({
    List<Movie>? items,
    int? page,
    bool? hasMore,
    String? query,
    bool? isLoadingMore,
    Object? loadMoreError = _unset,
    Object? searchError = _unset,
  }) {
    return TmdbState(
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

class TmdbController extends AsyncNotifier<TmdbState> {
  int _requestId = 0;
  bool _isLoadingMore = false;

  TmdbService get _service => ref.read(tmdbServiceProvider);

  @override
  Future<TmdbState> build() async {
    final result = await _service.fetchMovies(page: 1);

    return TmdbState(
      items: List.unmodifiable(result.items),
      page: result.page,
      hasMore: result.hasMore,
    );
  }

  Future<void> search(String query) async {
    final trimmedQuery = query.trim();
    final validationError = validateSearchQuery(trimmedQuery);

    if (validationError != null) {
      final current = state.valueOrNull;
      if (current != null) {
        state = AsyncData(
          current.copyWith(searchError: validationError),
        );
      }
      return;
    }

    final requestId = ++_requestId;
    _isLoadingMore = false;
    state = const AsyncLoading();

    try {
      final result = await _service.fetchMovies(
        page: 1,
        query: trimmedQuery.isEmpty ? null : trimmedQuery,
      );

      if (requestId != _requestId) return;

      state = AsyncData(
        TmdbState(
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

  Future<void> loadNextPage() async {
    final current = state.valueOrNull;

    if (current == null || !current.hasMore || _isLoadingMore) {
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

      final result = await _service.fetchMovies(
        page: nextPage,
        query: current.query.isEmpty ? null : current.query,
      );

      if (requestId != _requestId) return;

      final latest = state.valueOrNull;
      if (latest == null) return;

      final existingIds = latest.items.map((item) => item.id).toSet();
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

  Future<void> retry() async {
    final current = state.valueOrNull;
    await search(current?.query ?? '');
  }
}
