import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_project/models/catalog_item.dart';
import 'package:flutter_project/providers/catalog_providers.dart';
import 'package:flutter_project/screens/catalog_screen.dart';
import 'package:flutter_project/widgets/catalog_item_card.dart';

CatalogItem _item(String id) => CatalogItem(
  id: id,
  title: 'Catalog item $id',
  description: 'A sample catalog description',
);

CatalogItem _itemWithImage(String id, String? imageUrl) => CatalogItem(
  id: id,
  title: 'Catalog item $id',
  description: 'A sample catalog description',
  imageUrl: imageUrl,
);

class _CatalogController extends CatalogController {
  _CatalogController({
    this.initialState = const CatalogState(),
    this.initialError,
    this.loadGate,
  });

  final CatalogState initialState;
  final Object? initialError;
  final Completer<CatalogState>? loadGate;
  final List<String> searches = [];
  int loadCalls = 0;
  int retryCalls = 0;
  bool failNextPage = false;

  @override
  Future<CatalogState> build() async {
    if (loadGate != null) return loadGate!.future;
    if (initialError != null) throw initialError!;
    return initialState;
  }

  @override
  Future<void> search(String query) async {
    searches.add(query);
    state = AsyncData(
      CatalogState(
        items: query.isEmpty ? initialState.items : [_item('search')],
        query: query,
      ),
    );
  }

  @override
  Future<void> loadNextPage() async {
    loadCalls++;
    final current = state.valueOrNull;
    if (current != null && current.hasMore) {
      if (failNextPage) {
        failNextPage = false;
        state = AsyncData(
          current.copyWith(
            isLoadingMore: false,
            loadMoreError: 'private pagination error',
          ),
        );
        return;
      }
      state = AsyncData(
        current.copyWith(
          items: [...current.items, _item('next')],
          page: current.page + 1,
          hasMore: false,
        ),
      );
    }
  }

  @override
  Future<void> retry() async {
    retryCalls++;
    state = AsyncData(initialState);
  }
}

void main() {
  Future<ProviderContainer> pumpCatalog(
    WidgetTester tester, {
    required _CatalogController controller,
    Size size = const Size(400, 800),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    final container = ProviderContainer(
      overrides: [
        catalogControllerProvider.overrideWith(() => controller),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: CatalogScreen()),
      ),
    );
    return container;
  }

  testWidgets(
    'shows loading, empty, and retryable error states',
    (tester) async {
      final gate = Completer<CatalogState>();
      await pumpCatalog(tester, controller: _CatalogController(loadGate: gate));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      gate.complete(const CatalogState());
      await tester.pumpAndSettle();
      expect(find.text('No catalog items are available.'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      final failed = _CatalogController(
        initialError: Exception('private detail'),
      );
      await pumpCatalog(tester, controller: failed);
      await tester.pumpAndSettle();
      expect(
        find.text('Something went wrong. Please try again.'),
        findsOneWidget,
      );
      expect(find.textContaining('private detail'), findsNothing);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(failed.retryCalls, 1);
      expect(find.text('No catalog items are available.'), findsOneWidget);
    },
  );

  testWidgets('validates search and submits valid live search queries', (
    tester,
  ) async {
    final controller = _CatalogController(
      initialState: CatalogState(items: [_item('1')]),
    );
    await pumpCatalog(tester, controller: controller);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'x' * 101);
    await tester.pump();
    expect(
      find.text('Search query must be 100 characters or less'),
      findsOneWidget,
    );
    expect(controller.searches, isEmpty);

    await tester.enterText(find.byType(TextField), 'phone');
    await tester.pumpAndSettle();
    expect(controller.searches, contains('phone'));
    expect(find.text('Catalog item search'), findsOneWidget);
  });

  testWidgets('uses a compact list and loads another page near the end', (
    tester,
  ) async {
    final controller = _CatalogController(
      initialState: CatalogState(
        items: List.generate(20, (index) => _item('$index')),
      ),
    );
    await pumpCatalog(tester, controller: controller);
    await tester.pumpAndSettle();

    expect(find.byType(ListView), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -1800));
    await tester.pumpAndSettle();
    expect(controller.loadCalls, greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows a safe load-more error and retries the next page', (
    tester,
  ) async {
    final controller = _CatalogController(
      initialState: CatalogState(
        items: List.generate(20, (index) => _item('$index')),
      ),
    )..failNextPage = true;
    await pumpCatalog(tester, controller: controller);
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -1800));
    await tester.pumpAndSettle();
    expect(
      find.text('Unable to load more items. Please try again.'),
      findsOneWidget,
    );
    expect(find.textContaining('private pagination error'), findsNothing);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(controller.loadCalls, greaterThan(1));
    expect(
      find.text('Unable to load more items. Please try again.'),
      findsNothing,
    );
  });

  testWidgets('uses a responsive grid at wide widths and image fallback', (
    tester,
  ) async {
    await pumpCatalog(
      tester,
      size: const Size(900, 800),
      controller: _CatalogController(
        initialState: CatalogState(items: [_item('1'), _item('2')]),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(GridView), findsOneWidget);
    expect(find.byType(CatalogItemCard), findsNWidgets(2));
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image && widget.image is AssetImage,
      ),
      findsNWidgets(2),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('falls back to the placeholder when a remote image fails', (
    tester,
  ) async {
    await pumpCatalog(
      tester,
      size: const Size(400, 800),
      controller: _CatalogController(
        initialState: CatalogState(
          items: [_itemWithImage('remote', 'https://example.invalid/item.png')],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byWidgetPredicate(
        (widget) => widget is Image && widget.image is AssetImage,
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
