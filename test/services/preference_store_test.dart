
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_project/services/preference_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late PreferenceStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = PreferenceStore();
  });

  group('PreferenceStore Tests', () {
    test('returns null when profile name is missing', () async {
      final result = await store.loadProfileName();

      expect(result, isNull);
    });

    test('saves and loads profile name', () async {
      await store.saveProfileName('Mohamed');

      final result = await store.loadProfileName();

      expect(result, 'Mohamed');
    });

    test('trims profile name before saving', () async {
      await store.saveProfileName('  Mohamed  ');

      final result = await store.loadProfileName();

      expect(result, 'Mohamed');
    });

    test('returns empty set when favorites are missing', () async {
      final result = await store.loadFavoriteIds();

      expect(result, isEmpty);
    });

    test('saves and loads favorite IDs', () async {
      final ids = {'1', '2', '3'};

      await store.saveFavoriteIds(ids);

      final result = await store.loadFavoriteIds();

      expect(result, ids);
    });

    test('favorite IDs do not contain duplicates', () async {
      await store.saveFavoriteIds({'1', '2', '3'});

      final result = await store.loadFavoriteIds();

      expect(result.length, 3);
      expect(result, {'1', '2', '3'});
    });

    test('keeps saved data when a new store is created', () async {
      await store.saveProfileName('Mohamed');
      await store.saveFavoriteIds({'1', '2', '3'});

      final newStore = PreferenceStore();

      expect(await newStore.loadProfileName(), 'Mohamed');
      expect(await newStore.loadFavoriteIds(), {'1', '2', '3'});
    });
  });
}
