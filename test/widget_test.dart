import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_project/main.dart';
import 'package:flutter_project/providers/profile_provider.dart';
import 'package:flutter_project/services/preference_store.dart';
import 'package:flutter_project/providers/catalog_providers.dart';
import 'package:flutter_project/services/catalog_service.dart';
import 'package:flutter_project/models/catalog_page.dart';
import 'package:flutter_project/models/catalog_item.dart';

class _TestProfileController extends ProfileController {
  @override
  Future<ProfileState> build() async {
    return const ProfileState(profileName: 'Test User');
  }
}

class _FakeCatalogService extends CatalogService {
  @override
  Future<CatalogPage> fetchPage({required int page, String? query}) async {
    return const CatalogPage(items: [], page: 1, hasMore: false);
  }
  @override
  void dispose() {}
}

class _FakePreferenceStore extends PreferenceStore {
  @override
  Future<Set<String>> loadFavoriteIds() async => {};
  @override
  Future<void> saveFavoriteIds(Set<String> ids) async {}
}

void main() {
  testWidgets('Catalog app displays the routed catalog screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileProvider.overrideWith(_TestProfileController.new),
          catalogServiceProvider.overrideWithValue(_FakeCatalogService()),
          preferenceStoreProvider.overrideWithValue(_FakePreferenceStore()),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Catalog'), findsWidgets);
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
