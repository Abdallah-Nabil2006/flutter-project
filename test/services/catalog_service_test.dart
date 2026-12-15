import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_project/services/catalog_service.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _RequestHandler = Future<ResponseBody> Function(RequestOptions options);

class _StubHttpClientAdapter implements HttpClientAdapter {
  _StubHttpClientAdapter(this._handler);

  final _RequestHandler _handler;
  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    return _handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Object body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

void main() {
  group('CatalogService', () {
    test('fetchPage requests paginated /products and maps response', () async {
      final adapter = _StubHttpClientAdapter((options) async {
        return _jsonResponse(<String, dynamic>{
          'products': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 3,
              'title': 'Powder Canister',
              'description': 'Setting powder.',
              'category': 'beauty',
              'thumbnail': 'https://cdn.dummyjson.com/p/3/thumb.webp',
            },
            <String, dynamic>{
              'id': 4,
              'title': 'Red Lipstick',
              'description': 'Classic matte lipstick.',
              'category': 'beauty',
              'thumbnail': 'https://cdn.dummyjson.com/p/4/thumb.webp',
            },
          ],
          'total': 10,
          'skip': 2,
          'limit': 2,
        });
      });

      final dio = Dio(BaseOptions(baseUrl: 'https://dummyjson.com'))
        ..httpClientAdapter = adapter;
      final service = CatalogService(dio: dio, pageSize: 2);

      final result = await service.fetchPage(page: 2);

      expect(adapter.lastRequest?.path, '/products');
      expect(adapter.lastRequest?.queryParameters, <String, dynamic>{
        'limit': 2,
        'skip': 2,
      });
      expect(result.page, 2);
      expect(result.hasMore, isTrue);
      expect(result.items, hasLength(2));
      expect(result.items.first.id, '3');
      expect(result.items.first.title, 'Powder Canister');
    });

    test('fetchPage uses /products/search when query is non-empty', () async {
      final adapter = _StubHttpClientAdapter((options) async {
        return _jsonResponse(<String, dynamic>{
          'products': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 101,
              'title': 'iPhone Charger',
              'description': 'Fast USB-C charger.',
              'category': 'mobile-accessories',
            },
          ],
          'total': 1,
          'skip': 0,
          'limit': 2,
        });
      });

      final dio = Dio(BaseOptions(baseUrl: 'https://dummyjson.com'))
        ..httpClientAdapter = adapter;
      final service = CatalogService(dio: dio, pageSize: 2);

      final result = await service.fetchPage(page: 1, query: '  phone  ');

      expect(adapter.lastRequest?.path, '/products/search');
      expect(adapter.lastRequest?.queryParameters, <String, dynamic>{
        'limit': 2,
        'skip': 0,
        'q': 'phone',
      });
      expect(result.hasMore, isFalse);
      expect(result.items.single.id, '101');
    });

    test('fetchItem requests /products/{id} and returns CatalogItem', () async {
      final adapter = _StubHttpClientAdapter((options) async {
        return _jsonResponse(<String, dynamic>{
          'id': 1,
          'title': 'Essence Mascara',
          'description': 'Volumizing mascara.',
          'category': 'beauty',
          'thumbnail': 'https://cdn.dummyjson.com/p/1/thumb.webp',
        });
      });

      final dio = Dio(BaseOptions(baseUrl: 'https://dummyjson.com'))
        ..httpClientAdapter = adapter;
      final service = CatalogService(dio: dio);

      final item = await service.fetchItem('1');

      expect(adapter.lastRequest?.path, '/products/1');
      expect(item.id, '1');
      expect(item.title, 'Essence Mascara');
      expect(item.category, 'beauty');
    });

    test(
      'translates connectivity DioExceptions into connectivity CatalogFailure',
      () async {
        for (final type in <DioExceptionType>[
          DioExceptionType.connectionError,
          DioExceptionType.connectionTimeout,
          DioExceptionType.receiveTimeout,
          DioExceptionType.sendTimeout,
        ]) {
          final adapter = _StubHttpClientAdapter((options) async {
            throw DioException(
              requestOptions: options,
              type: type,
              message: 'Simulated network failure ($type)',
            );
          });

          final dio = Dio(BaseOptions(baseUrl: 'https://dummyjson.com'))
            ..httpClientAdapter = adapter;
          final service = CatalogService(dio: dio);

          await expectLater(
            service.fetchPage(page: 1),
            throwsA(
              isA<CatalogFailure>()
                  .having(
                    (f) => f.type,
                    'type',
                    CatalogFailureType.connectivity,
                  )
                  .having((f) => f.isConnectivity, 'isConnectivity', isTrue)
                  .having((f) => f.isServer, 'isServer', isFalse)
                  .having((f) => f.statusCode, 'statusCode', isNull),
            ),
          );
        }
      },
    );

    test(
      'translates HTTP error responses into server CatalogFailure',
      () async {
        final adapter500 = _StubHttpClientAdapter((options) async {
          return _jsonResponse(<String, dynamic>{
            'message': 'Internal database trace leaked',
          }, statusCode: 500);
        });

        final dio500 = Dio(BaseOptions(baseUrl: 'https://dummyjson.com'))
          ..httpClientAdapter = adapter500;
        final service500 = CatalogService(dio: dio500);

        await expectLater(
          service500.fetchPage(page: 1),
          throwsA(
            isA<CatalogFailure>()
                .having((f) => f.type, 'type', CatalogFailureType.server)
                .having((f) => f.isServer, 'isServer', isTrue)
                .having((f) => f.isConnectivity, 'isConnectivity', isFalse)
                .having((f) => f.statusCode, 'statusCode', 500)
                .having(
                  (f) => f.message.contains('database trace'),
                  'hides raw server body',
                  isFalse,
                ),
          ),
        );

        final adapter404 = _StubHttpClientAdapter((options) async {
          return _jsonResponse(<String, dynamic>{
            'message': "Product with id '9999' not found",
          }, statusCode: 404);
        });

        final dio404 = Dio(BaseOptions(baseUrl: 'https://dummyjson.com'))
          ..httpClientAdapter = adapter404;
        final service404 = CatalogService(dio: dio404);

        await expectLater(
          service404.fetchItem('9999'),
          throwsA(
            isA<CatalogFailure>()
                .having((f) => f.type, 'type', CatalogFailureType.server)
                .having((f) => f.isNotFound, 'isNotFound', isTrue)
                .having((f) => f.statusCode, 'statusCode', 404),
          ),
        );
      },
    );

    test(
      'translates malformed response payload into invalidResponse failure',
      () async {
        final adapter = _StubHttpClientAdapter((options) async {
          return _jsonResponse(<String, dynamic>{'unexpected': true});
        });

        final dio = Dio(BaseOptions(baseUrl: 'https://dummyjson.com'))
          ..httpClientAdapter = adapter;
        final service = CatalogService(dio: dio);

        await expectLater(
          service.fetchPage(page: 1),
          throwsA(
            isA<CatalogFailure>().having(
              (f) => f.type,
              'type',
              CatalogFailureType.invalidResponse,
            ),
          ),
        );
      },
    );
  });
}
