import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_project/models/movie.dart';
import 'package:flutter_project/providers/favorites_provider.dart';
import 'package:flutter_project/providers/tmdb_providers.dart';
import 'package:flutter_project/screens/favorites_screen.dart';
import 'package:flutter_project/services/tmdb_service.dart';
import 'package:flutter_project/widgets/movie_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _savedMovie = Movie(
  id: 'saved-1',
  title: 'Saved movie',
  overview: 'A saved movie overview',
  rating: 9.0,
);

class _FavoritesController extends FavoritesController {
  _FavoritesController(
    this.initialIds, {
    this.initialError,
    this.loadGate,
  });

  final Set<String> initialIds;
  final Object? initialError;
  final Completer<Set<String>>? loadGate;
  int retryCalls = 0;

  @override
  Future<Set<String>> build() async {
    if (loadGate != null) return loadGate!.future;
    if (initialError != null) throw initialError!;
    return initialIds;
  }

  @override
  Future<void> retry() async {
    retryCalls++;
    state = AsyncData(Set.unmodifiable(initialIds));
  }

  @override
  Future<void> toggleFavorite(String id) async {
    final updated = Set<String>.from(state.valueOrNull ?? {});
    if (!updated.add(id)) updated.remove(id);
    state = AsyncData(Set.unmodifiable(updated));
  }
}

void main() {
  Future<ProviderContainer> pumpFavorites(
    WidgetTester tester, {
    required _FavoritesController controller,
    Size size = const Size(400, 800),
    String? saveError,
    bool resolveItem = true,
    bool failItem = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    final overrides = <Override>[
      favoritesProvider.overrideWith(() => controller),
      favoritesSaveErrorProvider.overrideWith((ref) => saveError),
      if (resolveItem)
        tmdbMovieProvider('saved-1').overrideWith((ref) async {
          if (failItem) throw const TmdbFailure.server();
          return _savedMovie;
        }),
    ];
    final container = ProviderContainer(overrides: overrides);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: FavoritesScreen()),
      ),
    );
    return container;
  }

  testWidgets('shows loading, empty, and retryable error states', (
    tester,
  ) async {
    final gate = Completer<Set<String>>();
    await pumpFavorites(
      tester,
      controller: _FavoritesController({}, loadGate: gate),
      resolveItem: false,
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    gate.complete({});
    await tester.pumpAndSettle();
    expect(find.text('You have not saved any favorites yet.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    final failed =
        _FavoritesController({}, initialError: Exception('private'));
    await pumpFavorites(tester, controller: failed, resolveItem: false);
    await tester.pumpAndSettle();
    expect(
      find.text('Something went wrong. Please try again.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(failed.retryCalls, 1);
    expect(find.text('You have not saved any favorites yet.'), findsOneWidget);
  });

  testWidgets('renders saved items, removes them, and shows save errors', (
    tester,
  ) async {
    final container = await pumpFavorites(
      tester,
      controller: _FavoritesController({'saved-1'}),
      saveError: 'Unable to update favorites. Please try again.',
    );
    await tester.pumpAndSettle();

    expect(find.byType(ListView), findsOneWidget);
    expect(find.text('Saved movie'), findsOneWidget);
    expect(
      find.text('Unable to update favorites. Please try again.'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Remove from favorites'));
    await tester.pumpAndSettle();
    expect(container.read(favoritesProvider).value, isEmpty);
    expect(find.text('You have not saved any favorites yet.'), findsOneWidget);
  });

  testWidgets('uses a responsive grid at wide widths', (tester) async {
    await pumpFavorites(
      tester,
      size: const Size(900, 800),
      controller: _FavoritesController({'saved-1'}),
    );
    await tester.pumpAndSettle();

    expect(find.byType(GridView), findsOneWidget);
    expect(find.byType(MovieCard), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('allows removing a favorite whose item failed to load', (
    tester,
  ) async {
    final container = await pumpFavorites(
      tester,
      controller: _FavoritesController({'saved-1'}),
      failItem: true,
    );
    await tester.pumpAndSettle();

    expect(
      find.text(
        'The movie service encountered an error. Please try again later.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Remove from favorites'));
    await tester.pumpAndSettle();
    expect(container.read(favoritesProvider).value, isEmpty);
    expect(find.text('You have not saved any favorites yet.'), findsOneWidget);
  });
}
