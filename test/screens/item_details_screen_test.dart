import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_project/models/movie.dart';
import 'package:flutter_project/providers/catalog_providers.dart';
import 'package:flutter_project/providers/favorites_provider.dart';
import 'package:flutter_project/providers/profile_provider.dart';
import 'package:flutter_project/providers/tmdb_providers.dart';
import 'package:flutter_project/screens/item_details_screen.dart';
import 'package:flutter_project/services/preference_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _movie = Movie(
  id: '42',
  title: 'Test Movie',
  overview: 'Full movie overview',
  category: 'Action',
  rating: 8.8,
  releaseDate: '2026-03-14',
);

class _FakePreferenceStore extends PreferenceStore {
  Set<String> favoriteIds = {};

  @override
  Future<Set<String>> loadFavoriteIds() async => favoriteIds;

  @override
  Future<void> saveFavoriteIds(Set<String> ids) async {
    favoriteIds = Set<String>.from(ids);
  }
}

void main() {
  Future<ProviderContainer> pumpDetails(
    WidgetTester tester, {
    required String itemId,
    Movie? initialMovie,
    List<Override> overrides = const [],
    _FakePreferenceStore? preferenceStore,
  }) async {
    final container = ProviderContainer(
      overrides: [
        ...overrides,
        preferenceStoreProvider.overrideWithValue(
          preferenceStore ?? _FakePreferenceStore(),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: ItemDetailsScreen(itemId: itemId, initialMovie: initialMovie),
        ),
      ),
    );
    return container;
  }

  testWidgets('loads an ID-only route and shows a retryable failure', (
    tester,
  ) async {
    var attempts = 0;
    final container = await pumpDetails(
      tester,
      itemId: '42',
      overrides: [
        tmdbMovieProvider('42').overrideWith((ref) async {
          attempts++;
          if (attempts == 1) throw Exception('private service detail');
          return _movie;
        }),
        catalogItemProvider('42').overrideWith((ref) async {
          throw Exception('private fallback detail');
        }),
      ],
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Unable to load item details. Please try again.'),
      findsOneWidget,
    );
    expect(find.textContaining('private service detail'), findsNothing);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Test Movie'), findsWidgets);
    expect(attempts, 2);
    expect(container.read(tmdbMovieProvider('42')).valueOrNull, _movie);
  });

  testWidgets('shows loading while resolving an ID-only movie', (tester) async {
    final gate = Completer<Movie>();
    await pumpDetails(
      tester,
      itemId: '42',
      overrides: [tmdbMovieProvider('42').overrideWith((ref) => gate.future)],
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    gate.complete(_movie);
    await tester.pumpAndSettle();
    expect(find.text('Test Movie'), findsWidgets);
  });

  testWidgets(
    'uses the supplied route movie and toggles persisted favorite state',
    (tester) async {
      final preferenceStore = _FakePreferenceStore();
      final container = await pumpDetails(
        tester,
        itemId: '42',
        initialMovie: _movie,
        preferenceStore: preferenceStore,
      );
      await tester.pumpAndSettle();

      expect(find.text('Action'), findsOneWidget);
      expect(find.text('TMDB score: 8.8 / 10'), findsOneWidget);
      expect(find.text('Release date: 2026-03-14'), findsOneWidget);
      expect(find.text('Overview'), findsOneWidget);
      expect(find.text('Add to favorites'), findsOneWidget);
      expect(
        tester.getSize(find.byType(Image).first).height,
        lessThanOrEqualTo(220),
      );
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Image && widget.image is AssetImage,
        ),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Add to favorites'));
      await tester.pumpAndSettle();
      expect(container.read(favoritesProvider).value, {'42'});
      expect(preferenceStore.favoriteIds, {'42'});
      expect(find.byTooltip('Remove from favorites'), findsOneWidget);
      expect(find.text('Remove from favorites'), findsOneWidget);

      await pumpDetails(
        tester,
        itemId: '42',
        initialMovie: _movie,
        preferenceStore: preferenceStore,
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Remove from favorites'), findsOneWidget);
    },
  );
}
