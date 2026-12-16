import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_project/models/movie.dart';
import 'package:flutter_project/providers/tmdb_providers.dart';
import 'package:flutter_project/screens/catalog_screen.dart';
import 'package:flutter_project/services/tmdb_service.dart';
import 'package:flutter_project/widgets/movie_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Movie _movie(String id) => Movie(
  id: id,
  title: 'Movie $id',
  overview: 'A sample movie overview',
  rating: 8.5,
);

Movie _movieWithImage(String id, String? posterUrl) => Movie(
  id: id,
  title: 'Movie $id',
  overview: 'A sample movie overview',
  posterUrl: posterUrl,
);

class _TmdbController extends TmdbController {
  _TmdbController({
    this.initialState = const TmdbState(),
    this.initialError,
    this.loadGate,
  });

  final TmdbState initialState;
  final Object? initialError;
  final Completer<TmdbState>? loadGate;
  final List<String> searches = [];
  int loadCalls = 0;
  int retryCalls = 0;
  bool failNextPage = false;

  @override
  Future<TmdbState> build() async {
    if (loadGate != null) return loadGate!.future;
    if (initialError != null) throw initialError!;
    return initialState;
  }

  @override
  Future<void> search(String query) async {
    searches.add(query);
    state = AsyncData(
      TmdbState(
        items: query.isEmpty ? initialState.items : [_movie('search')],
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
          items: [...current.items, _movie('next')],
          page: current.page + 1,
          hasMore: false,
          loadMoreError: null,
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
    required _TmdbController controller,
    Size size = const Size(400, 800),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    final container = ProviderContainer(
      overrides: [tmdbControllerProvider.overrideWith(() => controller)],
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

  testWidgets('shows loading, empty, and retryable error states', (
    tester,
  ) async {
    final gate = Completer<TmdbState>();
    await pumpCatalog(tester, controller: _TmdbController(loadGate: gate));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    gate.complete(const TmdbState());
    await tester.pumpAndSettle();
    expect(find.text('No movies are available.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    final failed = _TmdbController(initialError: Exception('private detail'));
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
    expect(find.text('No movies are available.'), findsOneWidget);
  });

  testWidgets('shows distinct TMDB connectivity and server error messages', (
    tester,
  ) async {
    const failures = <(TmdbFailure, String)>[
      (
        TmdbFailure.connectivity(),
        'Unable to reach movie service. Please check your internet connection and try again.',
      ),
      (
        TmdbFailure.server(),
        'The movie service encountered an error. Please try again later.',
      ),
    ];

    for (final (failure, message) in failures) {
      await tester.pumpWidget(const SizedBox.shrink());
      await pumpCatalog(
        tester,
        controller: _TmdbController(initialError: failure),
      );
      await tester.pumpAndSettle();
      expect(find.text(message), findsOneWidget);
    }
  });

  testWidgets('validates search and submits valid live search queries', (
    tester,
  ) async {
    final controller = _TmdbController(
      initialState: TmdbState(items: [_movie('1')]),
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

    await tester.enterText(find.byType(TextField), 'batman');
    await tester.pumpAndSettle();
    expect(controller.searches, contains('batman'));
    expect(find.text('Movie search'), findsOneWidget);
  });

  testWidgets('uses a compact list and loads another page near the end', (
    tester,
  ) async {
    final controller = _TmdbController(
      initialState: TmdbState(
        items: List.generate(20, (index) => _movie('$index')),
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
    final controller = _TmdbController(
      initialState: TmdbState(
        items: List.generate(20, (index) => _movie('$index')),
      ),
    )..failNextPage = true;
    await pumpCatalog(tester, controller: controller);
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -1800));
    await tester.pumpAndSettle();
    expect(
      find.text('Unable to load more movies. Please try again.'),
      findsOneWidget,
    );
    expect(find.textContaining('private pagination error'), findsNothing);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(controller.loadCalls, greaterThan(1));
    expect(
      find.text('Unable to load more movies. Please try again.'),
      findsNothing,
    );
  });

  testWidgets('uses a responsive grid at wide widths and image fallback', (
    tester,
  ) async {
    await pumpCatalog(
      tester,
      size: const Size(900, 800),
      controller: _TmdbController(
        initialState: TmdbState(items: [_movie('1'), _movie('2')]),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(GridView), findsOneWidget);
    expect(find.byType(MovieCard), findsNWidgets(2));
    expect(
      find.byWidgetPredicate(
        (widget) => widget is Image && widget.image is AssetImage,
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
      controller: _TmdbController(
        initialState: TmdbState(
          items: [
            _movieWithImage('remote', 'https://example.invalid/movie.png'),
          ],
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
