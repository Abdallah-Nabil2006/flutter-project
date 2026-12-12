import 'package:flutter/foundation.dart';

import '../core/config/app_config.dart';
import 'catalog_item.dart';

/// Immutable paginated slice of [CatalogItem] entries returned by the catalog API.
@immutable
class CatalogPage {
  const CatalogPage({
    required this.items,
    required this.page,
    required this.hasMore,
    this.total,
  });

  /// Parses a [CatalogPage] from a DummyJSON paginated products payload.
  ///
  /// Expects a `"products"` JSON array. Individual malformed item entries are
  /// skipped without failing the rest of the page, while a missing or invalid
  /// `"products"` container throws a [FormatException].
  factory CatalogPage.fromJson(
    Map<String, dynamic> json, {
    required int page,
    int pageSize = AppConfig.defaultPageSize,
  }) {
    if (page < 1) {
      throw ArgumentError.value(page, 'page', 'Page must be 1 or greater.');
    }
    if (pageSize < 1) {
      throw ArgumentError.value(
        pageSize,
        'pageSize',
        'Page size must be 1 or greater.',
      );
    }

    final rawProducts = json['products'];
    if (rawProducts is! List) {
      throw const FormatException(
        'Missing or invalid "products" list in CatalogPage JSON.',
      );
    }

    final parsedItems = <CatalogItem>[];
    for (final entry in rawProducts) {
      if (entry is! Map) {
        continue;
      }
      try {
        final itemMap = Map<String, dynamic>.from(entry);
        parsedItems.add(CatalogItem.fromJson(itemMap));
      } on FormatException {
        // Skip individual malformed items so valid catalog entries still render.
      }
    }

    final total = _parseNonNegativeInt(json['total']);
    final skip = _parseNonNegativeInt(json['skip']) ?? (page - 1) * pageSize;

    final bool hasMore;
    if (rawProducts.isEmpty || parsedItems.isEmpty) {
      hasMore = false;
    } else if (total != null) {
      hasMore = (skip + rawProducts.length) < total;
    } else {
      hasMore = rawProducts.length >= pageSize;
    }

    return CatalogPage(
      items: List<CatalogItem>.unmodifiable(parsedItems),
      page: page,
      hasMore: hasMore,
      total: total,
    );
  }

  final List<CatalogItem> items;
  final int page;
  final bool hasMore;
  final int? total;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is CatalogPage &&
        listEquals(other.items, items) &&
        other.page == page &&
        other.hasMore == hasMore &&
        other.total == total;
  }

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(items), page, hasMore, total);

  @override
  String toString() {
    return 'CatalogPage(page: $page, items: ${items.length}, hasMore: $hasMore, total: $total)';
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
