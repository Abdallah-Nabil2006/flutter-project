import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_project/providers/catalog_providers.dart';
import 'package:flutter_project/services/catalog_service.dart';
import 'package:flutter_project/models/catalog_item.dart';
import 'package:flutter_project/models/catalog_page.dart';

class FakeCatalogService extends CatalogService {
  FakeCatalogService() : super();

  final Map<String, CatalogPage> responses = {};
  final Map<String, CatalogItem> items = {};

  final List<String> requests = [];

  bool failFirstRequest = false;
  bool failNextPage = false;

  @override
  Future<CatalogPage> fetchPage({
    required int page,
    String? query,
  }) async {
    final key = '${query ?? ''}:$page';

    requests.add(key);

    if (failFirstRequest) {
      failFirstRequest = false;
      throw const CatalogFailure.connectivity();
    }

    if (failNextPage && page > 1) {
      throw const CatalogFailure.connectivity();
    }

    final response = responses[key];

    if (response == null) {
      throw const CatalogFailure.server();
    }

    return response;
  }

  @override
  Future<CatalogItem> fetchItem(String id) async {
    final item = items[id];

    if (item == null) {
      throw const CatalogFailure.server(
        statusCode: 404,
      );
    }

    return item;
  }

  @override
  void dispose() {}
}

CatalogItem createItem(String id, String title) {
  return CatalogItem(
    id: id,
    title: title,
    description: 'Test description',
    category: 'electronics',
  );
}

void main() {
  late FakeCatalogService fakeService;
  late ProviderContainer container;

  setUp(() {
    fakeService = FakeCatalogService();

    container = ProviderContainer(
      overrides: [
        catalogServiceProvider.overrideWithValue(fakeService),
      ],
    );
  });

  tearDown(() {
    container.dispose();
    fakeService.dispose();
  });

  test('loads first catalog page successfully', () async {
    fakeService.responses[':1'] = CatalogPage(
      items: [
        createItem('1', 'Product 1'),
        createItem('2', 'Product 2'),
      ],
      page: 1,
      hasMore: true,
      total: 4,
    );

    final result = await container.read(
      catalogControllerProvider.future,
    );

    expect(result.items.length, 2);
    expect(result.page, 1);
    expect(result.hasMore, true);
  });

  test('returns empty catalog when no products exist', () async {
    fakeService.responses[':1'] = const CatalogPage(
      items: [],
      page: 1,
      hasMore: false,
      total: 0,
    );

    final result = await container.read(
      catalogControllerProvider.future,
    );

    expect(result.items, isEmpty);
    expect(result.hasMore, false);
  });

  test('loads a single catalog item by ID', () async {
    final item = createItem('1', 'Product 1');

    fakeService.items['1'] = item;

    final result = await container.read(
      catalogItemProvider('1').future,
    );

    expect(result.id, '1');
    expect(result.title, 'Product 1');
  });

  test('searches catalog successfully', () async {
    fakeService.responses[':1'] = CatalogPage(
      items: [createItem('1', 'Product 1')],
      page: 1,
      hasMore: true,
      total: 2,
    );

    fakeService.responses['phone:1'] = CatalogPage(
      items: [createItem('2', 'Phone')],
      page: 1,
      hasMore: false,
      total: 1,
    );

    await container.read(catalogControllerProvider.future);

    await container
        .read(catalogControllerProvider.notifier)
        .search('phone');

    final result = container
        .read(catalogControllerProvider)
        .value!;

    expect(result.query, 'phone');
    expect(result.items.length, 1);
    expect(result.items.first.title, 'Phone');
  });

  test('loads next page and prevents duplicate products', () async {
    fakeService.responses[':1'] = CatalogPage(
      items: [
        createItem('1', 'Product 1'),
        createItem('2', 'Product 2'),
      ],
      page: 1,
      hasMore: true,
      total: 3,
    );

    fakeService.responses[':2'] = CatalogPage(
      items: [
        createItem('2', 'Product 2'),
        createItem('3', 'Product 3'),
      ],
      page: 2,
      hasMore: false,
      total: 3,
    );

    await container.read(catalogControllerProvider.future);

    await container
        .read(catalogControllerProvider.notifier)
        .loadNextPage();

    final result = container
        .read(catalogControllerProvider)
        .value!;

    expect(result.items.length, 3);
    expect(
      result.items.map((item) => item.id).toSet().length,
      3,
    );
    expect(result.page, 2);
    expect(result.hasMore, false);
  });

  test('preserves loaded products when next page fails', () async {
    fakeService.responses[':1'] = CatalogPage(
      items: [createItem('1', 'Product 1')],
      page: 1,
      hasMore: true,
      total: 2,
    );

    await container.read(catalogControllerProvider.future);

    fakeService.failNextPage = true;

    await container
        .read(catalogControllerProvider.notifier)
        .loadNextPage();

    final result = container
        .read(catalogControllerProvider)
        .value!;

    expect(result.items.length, 1);
    expect(result.items.first.id, '1');
    expect(result.loadMoreError, isNotNull);
  });

  test('retries catalog loading after failure', () async {
    fakeService.failFirstRequest = true;

    await expectLater(
      container.read(catalogControllerProvider.future),
      throwsA(isA<CatalogFailure>()),
    );

    fakeService.responses[':1'] = CatalogPage(
      items: [createItem('1', 'Product 1')],
      page: 1,
      hasMore: false,
      total: 1,
    );

    await container
        .read(catalogControllerProvider.notifier)
        .retry();

    final result = container
        .read(catalogControllerProvider)
        .value!;

    expect(result.items.length, 1);
    expect(result.items.first.id, '1');
  });
}