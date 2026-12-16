import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_project/providers/profile_provider.dart';
import 'package:flutter_project/services/preference_store.dart';

class _FakePreferenceStore extends PreferenceStore {
  String? profileName;
  String? emailOrContact;
  String? password;
  bool isAuthenticated = false;
  bool failLoading = false;
  bool failSaving = false;

  @override
  Future<String?> loadProfileName() async {
    if (failLoading) throw Exception('Loading profile failed');
    return profileName;
  }

  @override
  Future<String?> loadEmailOrContact() async => emailOrContact;

  @override
  Future<bool> loadIsAuthenticated() async => isAuthenticated;

  @override
  Future<void> saveProfileName(String name) async {
    if (failSaving) throw Exception('Saving profile failed');
    profileName = name.trim();
  }

  @override
  Future<void> saveAuthDetails({
    required String name,
    required String emailOrContact,
    required String password,
  }) async {
    if (failSaving) throw Exception('Saving profile failed');
    profileName = name.trim();
    this.emailOrContact = emailOrContact.trim();
    this.password = password;
    isAuthenticated = true;
  }

  @override
  Future<bool> authenticate({
    required String emailOrContact,
    required String password,
  }) async {
    final matches =
        this.emailOrContact?.toLowerCase() ==
            emailOrContact.trim().toLowerCase() &&
        this.password == password;
    isAuthenticated = matches;
    return matches;
  }
}

void main() {
  late _FakePreferenceStore fakeStore;
  late ProviderContainer container;

  setUp(() {
    fakeStore = _FakePreferenceStore();
    container = ProviderContainer(
      overrides: [preferenceStoreProvider.overrideWithValue(fakeStore)],
    );
  });

  tearDown(() {
    container.dispose();
  });

  test('loads saved profile and persisted session state', () async {
    fakeStore
      ..profileName = 'Ammar'
      ..emailOrContact = 'ammar@example.com'
      ..isAuthenticated = true;

    final result = await container.read(profileProvider.future);

    expect(result.profileName, 'Ammar');
    expect(result.emailOrContact, 'ammar@example.com');
    expect(result.isAuthenticated, isTrue);
  });

  test(
    'registers complete credentials and authenticates the profile',
    () async {
      await container.read(profileProvider.future);

      await container
          .read(profileProvider.notifier)
          .saveAuthDetails(
            name: '  Ammar Shouib  ',
            emailOrContact: 'ammar@example.com',
            password: 'secret12',
          );

      final result = container.read(profileProvider).value!;
      expect(result.profileName, 'Ammar Shouib');
      expect(result.emailOrContact, 'ammar@example.com');
      expect(result.isAuthenticated, isTrue);
      expect(fakeStore.password, 'secret12');
    },
  );

  test('rejects invalid credentials without authenticating', () async {
    fakeStore
      ..profileName = 'Ammar'
      ..emailOrContact = 'ammar@example.com'
      ..password = 'secret12';
    await container.read(profileProvider.future);
    container.read(profileProvider.notifier).toggleAuthMode();

    await container
        .read(profileProvider.notifier)
        .saveAuthDetails(
          emailOrContact: 'ammar@example.com',
          password: 'wrong-password',
        );

    final result = container.read(profileProvider).value!;
    expect(result.isAuthenticated, isFalse);
    expect(result.saveError, 'Email/contact or password is incorrect.');
  });

  test('rejects incomplete signup details before saving', () async {
    await container.read(profileProvider.future);

    await container
        .read(profileProvider.notifier)
        .saveAuthDetails(name: 'Ammar', emailOrContact: '', password: '');

    final result = container.read(profileProvider).value!;
    expect(result.isAuthenticated, isFalse);
    expect(result.saveError, 'Please enter your email or contact number');
  });

  test('surfaces storage failures without authenticating', () async {
    await container.read(profileProvider.future);
    fakeStore.failSaving = true;

    await container
        .read(profileProvider.notifier)
        .saveAuthDetails(
          name: 'Ammar',
          emailOrContact: 'ammar@example.com',
          password: 'secret12',
        );

    final result = container.read(profileProvider).value!;
    expect(result.isAuthenticated, isFalse);
    expect(result.saveError, 'Unable to save your account. Please try again.');
    expect(result.isSaving, isFalse);
  });
}
