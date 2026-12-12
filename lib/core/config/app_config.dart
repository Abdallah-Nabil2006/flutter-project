/// Centralized application configuration constants.
///
/// Holds public catalog API endpoints, pagination defaults, network timeouts,
/// and local asset paths. No secrets or API keys are stored here.
class AppConfig {
  const AppConfig._();

  static const String appName = 'Catalog Explorer';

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
