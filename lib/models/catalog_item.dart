import 'package:flutter/foundation.dart';

const Object _unset = Object();

/// Immutable domain model representing a single catalog entry.
@immutable
class CatalogItem {
  const CatalogItem({
    required this.id,
    required this.title,
    required this.description,
    this.imageUrl,
    this.category,
  });

  /// Parses a [CatalogItem] from a JSON map returned by the catalog API.
  ///
  /// Throws a [FormatException] when required fields (`id` or `title`) are
  /// missing, empty, or have incompatible types. Optional fields
  /// (`description`, `imageUrl`, `category`) fall back safely when missing or
  /// malformed.
  factory CatalogItem.fromJson(Map<String, dynamic> json) {
    final id = _parseId(json['id']);
    if (id == null) {
      throw const FormatException(
        'Missing or invalid "id" field in CatalogItem JSON.',
      );
    }

    final title = _parseNonEmptyString(json['title']);
    if (title == null) {
      throw const FormatException(
        'Missing or invalid "title" field in CatalogItem JSON.',
      );
    }

    final description = _parseOptionalText(json['description']);
    final imageUrl = _parseImageUrl(json);
    final category = _parseNonEmptyString(json['category']);

    return CatalogItem(
      id: id,
      title: title,
      description: description,
      imageUrl: imageUrl,
      category: category,
    );
  }

  final String id;
  final String title;
  final String description;
  final String? imageUrl;
  final String? category;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'description': description,
      'imageUrl': imageUrl,
      'category': category,
    };
  }

  CatalogItem copyWith({
    String? id,
    String? title,
    String? description,
    Object? imageUrl = _unset,
    Object? category = _unset,
  }) {
    return CatalogItem(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      imageUrl: identical(imageUrl, _unset)
          ? this.imageUrl
          : imageUrl as String?,
      category: identical(category, _unset)
          ? this.category
          : category as String?,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is CatalogItem &&
        other.id == id &&
        other.title == title &&
        other.description == description &&
        other.imageUrl == imageUrl &&
        other.category == category;
  }

  @override
  int get hashCode => Object.hash(id, title, description, imageUrl, category);

  @override
  String toString() {
    return 'CatalogItem(id: $id, title: $title, category: $category)';
  }

  static String? _parseId(Object? value) {
    if (value is String) {
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    if (value is int) {
      return value.toString();
    }
    if (value is num && value.isFinite && value % 1 == 0) {
      return value.toInt().toString();
    }
    return null;
  }

  static String? _parseNonEmptyString(Object? value) {
    if (value is! String) {
      return null;
    }
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static String _parseOptionalText(Object? value) {
    if (value is! String) {
      return '';
    }
    return value.trim();
  }

  static String? _parseImageUrl(Map<String, dynamic> json) {
    final directThumbnail = _parseValidImageUrl(json['thumbnail']);
    if (directThumbnail != null) {
      return directThumbnail;
    }

    final canonicalImageUrl = _parseValidImageUrl(json['imageUrl']);
    if (canonicalImageUrl != null) {
      return canonicalImageUrl;
    }

    final rawImages = json['images'];
    if (rawImages is List) {
      for (final entry in rawImages) {
        final candidate = _parseValidImageUrl(entry);
        if (candidate != null) {
          return candidate;
        }
      }
    }

    return null;
  }

  static String? _parseValidImageUrl(Object? value) {
    final text = _parseNonEmptyString(value);
    if (text == null) {
      return null;
    }
    final uri = Uri.tryParse(text);
    if (uri == null || !uri.hasScheme) {
      return null;
    }
    if (uri.scheme != 'http' && uri.scheme != 'https') {
      return null;
    }
    return uri.host.isEmpty ? null : text;
  }
}
