import 'package:flutter/foundation.dart';

import 'catalog_item.dart';

const Object _unset = Object();

Movie catalogItemToMovie(CatalogItem item) => Movie.fromCatalogItem(item);

/// Immutable domain model representing a single TMDB Movie entry.
@immutable
class Movie {
  const Movie({
    required this.id,
    required this.title,
    required this.overview,
    this.posterUrl,
    this.backdropUrl,
    this.rating,
    this.releaseDate,
    this.category,
  });

  /// Converts a legacy [CatalogItem] into a [Movie].
  factory Movie.fromCatalogItem(CatalogItem item) {
    return Movie(
      id: item.id,
      title: item.title,
      overview: item.description,
      posterUrl: item.imageUrl,
      category: item.category,
    );
  }

  /// Parses a [Movie] from a JSON map returned by the TMDB API or local storage.
  factory Movie.fromJson(Map<String, dynamic> json) {
    final id = _parseId(json['id']);
    if (id == null) {
      throw const FormatException(
        'Missing or invalid "id" field in Movie JSON.',
      );
    }

    final title = _parseNonEmptyString(json['title'] ?? json['name']);
    if (title == null) {
      throw const FormatException(
        'Missing or invalid "title" field in Movie JSON.',
      );
    }

    final overview = _parseOptionalText(
      json['overview'] ?? json['description'],
    );
    final posterUrl = _parsePosterUrl(json);
    final backdropUrl = _parseBackdropUrl(json);
    final rating = _parseRating(json['vote_average'] ?? json['rating']);
    final releaseDate = _parseNonEmptyString(
      json['release_date'] ?? json['first_air_date'],
    );
    final category = _parseNonEmptyString(json['category']);

    return Movie(
      id: id,
      title: title,
      overview: overview,
      posterUrl: posterUrl,
      backdropUrl: backdropUrl,
      rating: rating,
      releaseDate: releaseDate,
      category: category,
    );
  }

  final String id;
  final String title;
  final String overview;
  final String? posterUrl;
  final String? backdropUrl;
  final double? rating;
  final String? releaseDate;
  final String? category;

  /// Compatibility getter for image URL.
  String? get imageUrl => posterUrl ?? backdropUrl;

  /// Compatibility getter for description text.
  String get description => overview;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'overview': overview,
      'posterUrl': posterUrl,
      'backdropUrl': backdropUrl,
      'rating': rating,
      'releaseDate': releaseDate,
      'category': category,
    };
  }

  Movie copyWith({
    String? id,
    String? title,
    String? overview,
    Object? posterUrl = _unset,
    Object? backdropUrl = _unset,
    Object? rating = _unset,
    Object? releaseDate = _unset,
    Object? category = _unset,
  }) {
    return Movie(
      id: id ?? this.id,
      title: title ?? this.title,
      overview: overview ?? this.overview,
      posterUrl: identical(posterUrl, _unset)
          ? this.posterUrl
          : posterUrl as String?,
      backdropUrl: identical(backdropUrl, _unset)
          ? this.backdropUrl
          : backdropUrl as String?,
      rating: identical(rating, _unset) ? this.rating : rating as double?,
      releaseDate: identical(releaseDate, _unset)
          ? this.releaseDate
          : releaseDate as String?,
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
    return other is Movie &&
        other.id == id &&
        other.title == title &&
        other.overview == overview &&
        other.posterUrl == posterUrl &&
        other.backdropUrl == backdropUrl &&
        other.rating == rating &&
        other.releaseDate == releaseDate &&
        other.category == category;
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    overview,
    posterUrl,
    backdropUrl,
    rating,
    releaseDate,
    category,
  );

  @override
  String toString() {
    return 'Movie(id: $id, title: $title, releaseDate: $releaseDate)';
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

  static double? _parseRating(Object? value) {
    if (value is num && value.isFinite) {
      return value.toDouble();
    }
    if (value is String) {
      return double.tryParse(value);
    }
    return null;
  }

  static String? _parsePosterUrl(Map<String, dynamic> json) {
    final direct = _parseNonEmptyString(json['posterUrl']);
    if (direct != null) {
      return direct;
    }

    final posterPath = _parseNonEmptyString(json['poster_path']);
    if (posterPath != null) {
      if (posterPath.startsWith('http://') ||
          posterPath.startsWith('https://')) {
        return posterPath;
      }
      return 'https://image.tmdb.org/t/p/w500$posterPath';
    }
    return null;
  }

  static String? _parseBackdropUrl(Map<String, dynamic> json) {
    final direct = _parseNonEmptyString(json['backdropUrl']);
    if (direct != null) {
      return direct;
    }

    final backdropPath = _parseNonEmptyString(json['backdrop_path']);
    if (backdropPath != null) {
      if (backdropPath.startsWith('http://') ||
          backdropPath.startsWith('https://')) {
        return backdropPath;
      }
      return 'https://image.tmdb.org/t/p/w780$backdropPath';
    }
    return null;
  }
}
