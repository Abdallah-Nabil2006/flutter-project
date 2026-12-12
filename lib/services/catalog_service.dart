import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../core/config/app_config.dart';
import '../models/catalog_item.dart';
import '../models/catalog_page.dart';

/// Categories of failures surfaced by [CatalogService].
enum CatalogFailureType {
  connectivity,
  server,
  invalidResponse,
  cancelled,
}

/// Typed, user-safe failure returned when catalog requests fail.
@immutable
class CatalogFailure implements Exception {
  const CatalogFailure({
    required this.type,
    required this.message,
    this.statusCode,
    this.cause,
  });

  const CatalogFailure.connectivity({
    String message =
        'Unable to reach the catalog. Please check your internet connection and try again.',
    Object? cause,
  }) : this(
         type: CatalogFailureType.connectivity,
         message: message,
         cause: cause,
       );

  const CatalogFailure.server({
    String message =
        'The catalog service encountered an error. Please try again later.',
    int? statusCode,
    Object? cause,
  }) : this(
         type: CatalogFailureType.server,
         message: message,
         statusCode: statusCode,
         cause: cause,
       );

  const CatalogFailure.invalidResponse({
    String message = 'Received unexpected data from the catalog service.',
    Object? cause,
  }) : this(
         type: CatalogFailureType.invalidResponse,
         message: message,
         cause: cause,
       );

  const CatalogFailure.cancelled({
    String message = 'The catalog request was cancelled.',
    Object? cause,
  }) : this(
         type: CatalogFailureType.cancelled,
         message: message,
         cause: cause,
       );

  final CatalogFailureType type;
  final String message;
  final int? statusCode;
  final Object? cause;

  bool get isConnectivity => type == CatalogFailureType.connectivity;
  bool get isServer => type == CatalogFailureType.server;
  bool get isNotFound =>
      type == CatalogFailureType.server && statusCode == 404;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is CatalogFailure &&
        other.type == type &&
        other.message == message &&
        other.statusCode == statusCode;
  }

  @override
  int get hashCode => Object.hash(type, message, statusCode);

  @override
  String toString() {
    return 'CatalogFailure(type: $type, statusCode: $statusCode, message: $message)';
  }
}

/// Verified Public Catalog API Contract (DummyJSON Products API):
///
/// - Base URL: `https://dummyjson.com` (no API key or authentication required).
/// - Paginated list endpoint:
///   `GET /products?limit={pageSize}&skip={(page - 1) * pageSize}`
/// - Search + pagination endpoint:
///   `GET /products/search?q={query}&limit={pageSize}&skip={(page - 1) * pageSize}`
/// - Single-item lookup endpoint:
///   `GET /products/{id}`
///
/// Verified JSON response shape:
/// - List & search envelope:
///   `{ "products": [ ... ], "total": int, "skip": int, "limit": int }`
/// - Product object fields mapped to [CatalogItem]:
///   - `id` (int/String) -> `CatalogItem.id` (String)
///   - `title` (String) -> `CatalogItem.title`
///   - `description` (String) -> `CatalogItem.description`
///   - `thumbnail` (String?, fallback to first valid URL in `images`) -> `CatalogItem.imageUrl`
///   - `category` (String?) -> `CatalogItem.category`
/// - Pagination termination (`CatalogPage.hasMore`):
///   `products.isNotEmpty && (skip + products.length) < total`
///
/// All [Dio] networking and [DioException] handling stays encapsulated inside
/// this service; UI widgets must never import or invoke [Dio] directly.
class CatalogService {
  CatalogService({
    Dio? dio,
    int pageSize = AppConfig.defaultPageSize,
  }) : assert(pageSize > 0, 'pageSize must be positive'),
       _pageSize = pageSize,
       _ownsDio = dio == null,
       _dio =
           dio ??
           Dio(
             BaseOptions(
               baseUrl: AppConfig.apiBaseUrl,
               connectTimeout: AppConfig.connectTimeout,
               receiveTimeout: AppConfig.receiveTimeout,
               sendTimeout: AppConfig.sendTimeout,
               headers: const <String, String>{
                 'Accept': 'application/json',
               },
             ),
           );

  final Dio _dio;
  final int _pageSize;
  final bool _ownsDio;

  /// Fetches a 1-based [page] of catalog items, optionally filtered by [query].
  Future<CatalogPage> fetchPage({
    required int page,
    String? query,
  }) async {
    if (page < 1) {
      throw ArgumentError.value(page, 'page', 'Page must be 1 or greater.');
    }

    final trimmedQuery = query?.trim();
    final isSearch = trimmedQuery != null && trimmedQuery.isNotEmpty;
    final skip = (page - 1) * _pageSize;

    final path = isSearch
        ? AppConfig.searchProductsEndpoint
        : AppConfig.productsEndpoint;
    final queryParameters = <String, dynamic>{
      'limit': _pageSize,
      'skip': skip,
      if (isSearch) 'q': trimmedQuery,
    };

    try {
      final response = await _dio.get<dynamic>(
        path,
        queryParameters: queryParameters,
      );
      final json = _requireJsonMap(response.data);
      return CatalogPage.fromJson(
        json,
        page: page,
        pageSize: _pageSize,
      );
    } on DioException catch (error) {
      throw _mapDioException(error);
    } on FormatException catch (error) {
      throw CatalogFailure.invalidResponse(cause: error);
    }
  }

  /// Fetches a single [CatalogItem] by its identifier [id].
  Future<CatalogItem> fetchItem(String id) async {
    final trimmedId = id.trim();
    if (trimmedId.isEmpty) {
      throw const CatalogFailure.invalidResponse(
        message: 'Catalog item identifier must not be empty.',
      );
    }

    final encodedId = Uri.encodeComponent(trimmedId);
    try {
      final response = await _dio.get<dynamic>(
        '${AppConfig.productsEndpoint}/$encodedId',
      );
      final json = _requireJsonMap(response.data);
      return CatalogItem.fromJson(json);
    } on DioException catch (error) {
      throw _mapDioException(error);
    } on FormatException catch (error) {
      throw CatalogFailure.invalidResponse(cause: error);
    }
  }

  /// Releases internal HTTP resources if this service created its own [Dio].
  void dispose() {
    if (_ownsDio) {
      _dio.close();
    }
  }

  Map<String, dynamic> _requireJsonMap(Object? data) {
    if (data is Map<String, dynamic>) {
      return data;
    }
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    throw const FormatException('Expected a JSON object response.');
  }

  CatalogFailure _mapDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
        return CatalogFailure.connectivity(
          message:
              'Connection timed out. Please check your internet connection and try again.',
          cause: error,
        );
      case DioExceptionType.sendTimeout:
        return CatalogFailure.connectivity(
          message:
              'Request timed out while sending data. Please check your internet connection.',
          cause: error,
        );
      case DioExceptionType.receiveTimeout:
        return CatalogFailure.connectivity(
          message:
              'The server took too long to respond. Please check your connection and try again.',
          cause: error,
        );
      case DioExceptionType.connectionError:
        return CatalogFailure.connectivity(
          message:
              'No internet connection. Please check your network and try again.',
          cause: error,
        );
      case DioExceptionType.badCertificate:
        return CatalogFailure.connectivity(
          message:
              'Unable to establish a secure connection to the catalog service.',
          cause: error,
        );
      case DioExceptionType.cancel:
        return CatalogFailure.cancelled(cause: error);
      case DioExceptionType.badResponse:
        final statusCode = error.response?.statusCode;
        return CatalogFailure.server(
          statusCode: statusCode,
          message: _serverMessageForStatus(statusCode),
          cause: error,
        );
      case DioExceptionType.unknown:
        if (_looksLikeConnectivityError(error)) {
          return CatalogFailure.connectivity(
            message:
                'Network error while reaching the catalog. Please check your connection.',
            cause: error,
          );
        }
        return CatalogFailure.server(
          statusCode: error.response?.statusCode,
          message:
              'An unexpected server error occurred. Please try again later.',
          cause: error,
        );
      default:
        if (_looksLikeConnectivityError(error)) {
          return CatalogFailure.connectivity(
            message:
                'Network error while reaching the catalog. Please check your connection.',
            cause: error,
          );
        }
        return CatalogFailure.server(
          statusCode: error.response?.statusCode,
          message:
              'An unexpected server error occurred. Please try again later.',
          cause: error,
        );
    }
  }

  String _serverMessageForStatus(int? statusCode) {
    if (statusCode == 404) {
      return 'The requested catalog item could not be found.';
    }
    if (statusCode == 429) {
      return 'Too many requests right now. Please wait a moment and try again.';
    }
    if (statusCode != null && statusCode >= 400 && statusCode < 500) {
      return 'The catalog request could not be processed ($statusCode).';
    }
    if (statusCode != null && statusCode >= 500) {
      return 'The catalog server is temporarily unavailable ($statusCode). Please try again later.';
    }
    return 'The catalog service returned an unexpected response.';
  }

  bool _looksLikeConnectivityError(DioException error) {
    final details = '${error.error ?? ''} ${error.message ?? ''}'.toLowerCase();
    return details.contains('socketexception') ||
        details.contains('failed host lookup') ||
        details.contains('network is unreachable') ||
        details.contains('connection refused') ||
        details.contains('connection reset') ||
        details.contains('handshakeexception') ||
        details.contains('xmlhttprequest error');
  }
}
