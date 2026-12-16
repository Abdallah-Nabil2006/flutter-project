/// Centralized application configuration constants.
///
/// Holds public catalog API endpoints, pagination defaults, network timeouts,
/// and local asset paths.
class AppConfig {
  const AppConfig._();

  static const String appName = 'Movie Explorer';

  /// Base URL for TMDB API v3.
  static const String tmdbBaseUrl = 'https://api.themoviedb.org/3';

  /// Centralized TMDB API key supporting environment override.
  static const String tmdbApiKey = String.fromEnvironment(
    'TMDB_API_KEY',
    defaultValue: 'ccdac1c375d898ef0ec9a0f533cc10c7',
  );

  /// Base URL for the verified public DummyJSON Products REST API.
  static const String apiBaseUrl = 'https://dummyjson.com';

  /// Endpoint for paginated catalog listing and single-item lookup (`/{id}`).
  static const String productsEndpoint = '/products';

  /// Endpoint for keyword search across catalog items (`?q=...`).
  static const String searchProductsEndpoint = '/products/search';

  /// Default number of items requested per page.
  static const int defaultPageSize = 20;

  /// Network timeout budgets applied to Dio requests.
  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 15);
  static const Duration sendTimeout = Duration(seconds: 10);

  /// Registered local fallback image asset for items without a remote image.
  static const String placeholderAssetPath =
      'assets/images/catalog_placeholder.png';
}
