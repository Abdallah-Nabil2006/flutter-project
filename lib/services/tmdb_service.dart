import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../core/config/app_config.dart';
import '../models/movie.dart';
import '../models/movies_page.dart';

/// Categories of failures surfaced by [TmdbService].
enum TmdbFailureType {
  connectivity,
  server,
  invalidResponse,
  cancelled,
}

/// Typed, user-safe failure returned when TMDB requests fail.
@immutable
class TmdbFailure implements Exception {
  const TmdbFailure({
    required this.type,
    required this.message,
    this.statusCode,
    this.cause,
  });

  const TmdbFailure.connectivity({
    String message =
        'Unable to reach movie service. Please check your internet connection and try again.',
    Object? cause,
  }) : this(
         type: TmdbFailureType.connectivity,
         message: message,
         cause: cause,
       );

  const TmdbFailure.server({
    String message =
        'The movie service encountered an error. Please try again later.',
    int? statusCode,
    Object? cause,
  }) : this(
         type: TmdbFailureType.server,
         message: message,
         statusCode: statusCode,
         cause: cause,
       );

  const TmdbFailure.invalidResponse({
    String message =
        'Received an unexpected response format from the movie service.',
    Object? cause,
  }) : this(
         type: TmdbFailureType.invalidResponse,
         message: message,
         cause: cause,
       );

  const TmdbFailure.cancelled({
    String message = 'The movie request was cancelled.',
    Object? cause,
  }) : this(
         type: TmdbFailureType.cancelled,
         message: message,
         cause: cause,
       );

  final TmdbFailureType type;
  final String message;
  final int? statusCode;
  final Object? cause;

  @override
  String toString() =>
      'TmdbFailure(type: $type, statusCode: $statusCode, message: $message)';
}

/// Service handling API communication for TMDB Movie Explorer.
class TmdbService {
  TmdbService({
    Dio? dio,
    String? baseUrl,
    String? apiKey,
  })  : _dio = dio ?? Dio(),
        _ownsDio = dio == null,
        _baseUrl = baseUrl ?? AppConfig.tmdbBaseUrl,
        _apiKey = apiKey ?? AppConfig.tmdbApiKey {
    _dio.options
      ..baseUrl = _baseUrl
      ..connectTimeout = AppConfig.connectTimeout
      ..receiveTimeout = AppConfig.receiveTimeout;

    // Avoid web sendTimeout issues on Flutter Web platform
    if (!kIsWeb) {
      _dio.options.sendTimeout = AppConfig.sendTimeout;
    }
  }

  final Dio _dio;
  final bool _ownsDio;
  final String _baseUrl;
  final String? _apiKey;

  void dispose() {
    if (_ownsDio) {
      _dio.close(force: true);
    }
  }

  String get _effectiveApiKey {
    final key = _apiKey;
    if (key != null && key.isNotEmpty) {
      return key;
    }
    return AppConfig.tmdbApiKey;
  }

  /// Fetches a paginated slice of movies (popular or search results).
  Future<MoviesPage> fetchMovies({
    int page = 1,
    String? query,
    CancelToken? cancelToken,
  }) async {
    try {
      final endpoint = query == null || query.trim().isEmpty
          ? '/movie/popular'
          : '/search/movie';

      final queryParams = <String, dynamic>{
        'api_key': _effectiveApiKey,
        'page': page,
        if (query != null && query.trim().isNotEmpty) 'query': query.trim(),
      };

      final response = await _dio.get<Map<String, dynamic>>(
        endpoint,
        queryParameters: queryParams,
        cancelToken: cancelToken,
      );

      final data = response.data;
      if (data == null) {
        throw const TmdbFailure.invalidResponse();
      }

      return MoviesPage.fromJson(data, page: page);
    } on DioException catch (e) {
      throw _mapDioException(e);
    } on FormatException catch (e) {
      throw TmdbFailure.invalidResponse(cause: e);
    }
  }

  /// Fetches details for a single movie by ID.
  Future<Movie> fetchMovieDetails(
    String id, {
    CancelToken? cancelToken,
  }) async {
    try {
      final queryParams = <String, dynamic>{
        'api_key': _effectiveApiKey,
      };

      final response = await _dio.get<Map<String, dynamic>>(
        '/movie/$id',
        queryParameters: queryParams,
        cancelToken: cancelToken,
      );

      final data = response.data;
      if (data == null) {
        throw const TmdbFailure.invalidResponse();
      }

      return Movie.fromJson(data);
    } on DioException catch (e) {
      throw _mapDioException(e);
    } on FormatException catch (e) {
      throw TmdbFailure.invalidResponse(cause: e);
    }
  }

  TmdbFailure _mapDioException(DioException error) {
    if (error.type == DioExceptionType.cancel) {
      return TmdbFailure.cancelled(cause: error);
    }
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError) {
      return TmdbFailure.connectivity(cause: error);
    }
    final response = error.response;
    if (response != null) {
      final statusCode = response.statusCode;
      if (statusCode == 401) {
        return TmdbFailure.server(
          message:
              'Invalid or missing TMDB API key. Please check your credentials.',
          statusCode: statusCode,
          cause: error,
        );
      }
      return TmdbFailure.server(
        statusCode: statusCode,
        cause: error,
      );
    }
    return TmdbFailure.connectivity(cause: error);
  }
}
