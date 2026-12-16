import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_project/services/preference_store.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('PreferenceStore', () {
    test('loadProfileName returns null when nothing is saved', () async {
      final store = PreferenceStore();
      expect(await store.loadProfileName(), isNull);
    });

    test('saveProfileName trims whitespace and loads saved name', () async {
      final store = PreferenceStore();

      await store.saveProfileName('  Mohamed Hossam  ');
      expect(await store.loadProfileName(), 'Mohamed Hossam');
    });

    test('saveProfileName removes key when value is empty or whitespace', () async {
      final store = PreferenceStore();

      await store.saveProfileName('Mohamed');
      expect(await store.loadProfileName(), 'Mohamed');

      await store.saveProfileName('   ');
      expect(await store.loadProfileName(), isNull);

      await store.saveProfileName('');
      expect(await store.loadProfileName(), isNull);
    });

    test('persists account credentials and restores an authenticated session',
        () async {
      final store = PreferenceStore();
      await store.saveAuthDetails(
        name: '  Mohammed  ',
        emailOrContact: 'mohammed@example.com',
        password: 'secret12',
      );

      expect(await store.loadProfileName(), 'Mohammed');
      expect(await store.loadEmailOrContact(), 'mohammed@example.com');
      expect(await store.loadIsAuthenticated(), isTrue);
    });

    test('sign in only succeeds for matching saved credentials', () async {
      final store = PreferenceStore();
      await store.saveAuthDetails(
        name: 'Mohammed',
        emailOrContact: 'mohammed@example.com',
        password: 'secret12',
      );

      expect(
        await store.authenticate(
          emailOrContact: 'mohammed@example.com',
          password: 'wrong-password',
        ),
        isFalse,
      );
      expect(
        await store.authenticate(
          emailOrContact: 'MOHAMMED@example.com',
          password: 'secret12',
        ),
        isTrue,
      );
      expect(await store.loadIsAuthenticated(), isTrue);
    });

    test('loadFavoriteIds returns empty set when nothing is saved', () async {
      final store = PreferenceStore();
      expect(await store.loadFavoriteIds(), isEmpty);
    });

    test('saveFavoriteIds saves and loads unique IDs', () async {
      final store = PreferenceStore();

      await store.saveFavoriteIds({'item_1', 'item_2'});
      final loaded = await store.loadFavoriteIds();

      expect(loaded, {'item_1', 'item_2'});
    });
  });
}