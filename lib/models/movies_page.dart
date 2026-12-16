import 'package:flutter/foundation.dart';

import '../core/config/app_config.dart';
import 'movie.dart';

/// Immutable paginated slice of [Movie] entries returned by TMDB API requests.
@immutable
class MoviesPage {
  const MoviesPage({
    required this.items,
    required this.page,
    required this.hasMore,
    this.total,
    this.totalPages,
  });

  /// Parses a [MoviesPage] from a TMDB API JSON payload (`"results"` array).
  factory MoviesPage.fromJson(
    Map<String, dynamic> json, {
    required int page,
    int pageSize = AppConfig.defaultPageSize,
  }) {
    if (page < 1) {
      throw ArgumentError.value(page, 'page', 'Page must be 1 or greater.');
    }

    final rawResults = json['results'] ?? json['items'] ?? json['products'];
    if (rawResults is! List) {
      throw const FormatException(
        'Missing or invalid "results" list in MoviesPage JSON.',
      );
    }

    final parsedItems = <Movie>[];
    for (final entry in rawResults) {
      if (entry is! Map) {
        continue;
      }
      try {
        final itemMap = Map<String, dynamic>.from(entry);
        parsedItems.add(Movie.fromJson(itemMap));
      } on FormatException {
        // Skip individual malformed items.
      }
    }

    final total = _parseNonNegativeInt(json['total_results'] ?? json['total']);
    final totalPages = _parseNonNegativeInt(json['total_pages']);
    final apiPage = _parseNonNegativeInt(json['page']) ?? page;

    final bool hasMore;
    if (rawResults.isEmpty || parsedItems.isEmpty) {
      hasMore = false;
    } else if (totalPages != null) {
      hasMore = apiPage < totalPages;
    } else if (total != null) {
      hasMore = parsedItems.length < total;
    } else {
      hasMore = rawResults.length >= pageSize;
    }

    return MoviesPage(
      items: List<Movie>.unmodifiable(parsedItems),
      page: apiPage,
      hasMore: hasMore,
      total: total,
      totalPages: totalPages,
    );
  }

  final List<Movie> items;
  final int page;
  final bool hasMore;
  final int? total;
  final int? totalPages;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is MoviesPage &&
        listEquals(other.items, items) &&
        other.page == page &&
        other.hasMore == hasMore &&
        other.total == total &&
        other.totalPages == totalPages;
  }

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(items), page, hasMore, total, totalPages);

  @override
  String toString() {
    return 'MoviesPage(page: $page, items: ${items.length}, hasMore: $hasMore, total: $total)';
  }

  static int? _parseNonNegativeInt(Object? value) {
    if (value is int && value >= 0) {
      return value;
    }
    if (value is num && value.isFinite && value >= 0 && value % 1 == 0) {
      return value.toInt();
    }
    return null;
  }
}
