import 'package:flutter_project/models/catalog_item.dart';
import 'package:flutter_project/models/catalog_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CatalogItem.fromJson', () {
    test('parses valid DummyJSON product payload', () {
      final json = <String, dynamic>{
        'id': 42,
        'title': '  Wireless Headphones  ',
        'description': '  Noise-cancelling over-ear headphones.  ',
        'category': 'electronics',
        'thumbnail': 'https://cdn.dummyjson.com/products/42/thumbnail.webp',
        'images': <String>[
          'https://cdn.dummyjson.com/products/42/1.webp',
        ],
      };

      final item = CatalogItem.fromJson(json);

      expect(item.id, '42');
      expect(item.title, 'Wireless Headphones');
      expect(item.description, 'Noise-cancelling over-ear headphones.');
      expect(
        item.imageUrl,
        'https://cdn.dummyjson.com/products/42/thumbnail.webp',
      );
      expect(item.category, 'electronics');
    });

    test('round-trips through toJson and fromJson with nullable fields', () {
      const original = CatalogItem(
        id: 'item-9',
        title: 'Minimal Desk Lamp',
        description: 'Warm LED desk lamp.',
        imageUrl: null,
        category: null,
      );

      final parsed = CatalogItem.fromJson(original.toJson());

      expect(parsed, original);
      expect(parsed.imageUrl, isNull);
      expect(parsed.category, isNull);
    });

    test('falls back to first valid entry in images when thumbnail is invalid', () {
      final item = CatalogItem.fromJson(<String, dynamic>{
        'id': '7',
        'title': 'Ceramic Mug',
        'description': 'Handcrafted stoneware mug.',
        'thumbnail': 'not-a-valid-url',
        'images': <dynamic>[
          123,
          'ftp://invalid.example.com/mug.png',
          'https://cdn.example.com/mug.png',
        ],
      });

      expect(item.imageUrl, 'https://cdn.example.com/mug.png');
    });

    test('handles malformed optional fields safely without throwing', () {
      final item = CatalogItem.fromJson(<String, dynamic>{
        'id': '11',
        'title': 'Notebook',
        'description': 12345,
        'thumbnail': '',
        'imageUrl': <String>['unexpected'],
        'category': '   ',
      });

      expect(item.id, '11');
      expect(item.title, 'Notebook');
      expect(item.description, '');
      expect(item.imageUrl, isNull);
      expect(item.category, isNull);
    });

    test('throws FormatException when required id or title is missing/invalid', () {
      expect(
        () => CatalogItem.fromJson(<String, dynamic>{
          'title': 'Missing ID',
        }),
        throwsFormatException,
      );

      expect(
        () => CatalogItem.fromJson(<String, dynamic>{
          'id': '   ',
          'title': 'Blank ID',
        }),
        throwsFormatException,
      );

      expect(
        () => CatalogItem.fromJson(<String, dynamic>{
          'id': true,
          'title': 'Boolean ID',
        }),
        throwsFormatException,
      );

      expect(
        () => CatalogItem.fromJson(<String, dynamic>{
          'id': 1,
          'title': null,
        }),
        throwsFormatException,
      );

      expect(
        () => CatalogItem.fromJson(<String, dynamic>{
          'id': 1,
          'title': 999,
        }),
        throwsFormatException,
      );
    });
  });

  group('CatalogPage.fromJson', () {
    test('computes hasMore true when more items remain on server', () {
      final page = CatalogPage.fromJson(
        <String, dynamic>{
          'products': <Map<String, dynamic>>[
            <String, dynamic>{'id': 1, 'title': 'Item 1', 'description': 'A'},
            <String, dynamic>{'id': 2, 'title': 'Item 2', 'description': 'B'},
          ],
          'total': 5,
          'skip': 0,
          'limit': 2,
        },
        page: 1,
        pageSize: 2,
      );

      expect(page.page, 1);
      expect(page.items, hasLength(2));
      expect(page.hasMore, isTrue);
      expect(page.total, 5);
    });

    test('computes hasMore false on final page and when products is empty', () {
      final finalPage = CatalogPage.fromJson(
        <String, dynamic>{
          'products': <Map<String, dynamic>>[
            <String, dynamic>{'id': 5, 'title': 'Item 5', 'description': 'E'},
          ],
          'total': 5,
          'skip': 4,
          'limit': 2,
        },
        page: 3,
        pageSize: 2,
      );

      expect(finalPage.hasMore, isFalse);

      final emptyPage = CatalogPage.fromJson(
        <String, dynamic>{
          'products': <dynamic>[],
          'total': 5,
          'skip': 6,
          'limit': 2,
        },
        page: 4,
        pageSize: 2,
      );

      expect(emptyPage.items, isEmpty);
      expect(emptyPage.hasMore, isFalse);
    });

    test('skips malformed item entries while keeping valid items', () {
      final page = CatalogPage.fromJson(
        <String, dynamic>{
          'products': <dynamic>[
            'not-a-map',
            <String, dynamic>{'id': null, 'title': 'Broken'},
            <String, dynamic>{'id': 3, 'title': 'Valid Item'},
          ],
          'total': 3,
          'skip': 0,
        },
        page: 1,
        pageSize: 3,
      );

      expect(page.items, hasLength(1));
      expect(page.items.first.id, '3');
      expect(page.hasMore, isFalse);
    });

    test('throws FormatException when products list is missing or invalid', () {
      expect(
        () => CatalogPage.fromJson(
          <String, dynamic>{'total': 10},
          page: 1,
        ),
        throwsFormatException,
      );
    });
  });
}
