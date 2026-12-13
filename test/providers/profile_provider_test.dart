import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_project/providers/profile_provider.dart';
import 'package:flutter_project/services/preference_store.dart';

class FakePreferenceStore extends PreferenceStore {
  String? profileName;
  bool failLoading = false;
  bool failSaving = false;

  @override
  Future<String?> loadProfileName() async {
    if (failLoading) {
      throw Exception('Loading profile failed');
    }

    return profileName;
  }

  @override
  Future<void> saveProfileName(String name) async {
    if (failSaving) {
      throw Exception('Saving profile failed');
    }

    profileName = name.trim();
  }
}

void main() {
  late FakePreferenceStore fakeStore;
  late ProviderContainer container;

  setUp(() {
    fakeStore = FakePreferenceStore();

    container = ProviderContainer(
      overrides: [
        preferenceStoreProvider.overrideWithValue(fakeStore),
      ],
    );
  });

  tearDown(() {
    container.dispose();
  });

  test('loads saved profile name successfully', () async {
    fakeStore.profileName = 'Ammar';

    final result = await container.read(profileProvider.future);

    expect(result.profileName, 'Ammar');
  });

  test('returns null when there is no saved profile name', () async {
    final result = await container.read(profileProvider.future);

    expect(result.profileName, isNull);
  });

  test('saves profile name after trimming extra spaces', () async {
    await container.read(profileProvider.future);

    await container
        .read(profileProvider.notifier)
        .saveProfileName('  Ammar Shouib  ');

    expect(
      container.read(profileProvider).value?.profileName,
      'Ammar Shouib',
    );

    expect(fakeStore.profileName, 'Ammar Shouib');
  });

  test('rejects empty or whitespace-only profile names', () async {
    await container.read(profileProvider.future);

    await container
        .read(profileProvider.notifier)
        .saveProfileName('   ');

    final result = container.read(profileProvider).value;

    expect(result?.profileName, isNull);
    expect(result?.saveError, isNotNull);
  });

  test('preserves previous name when saving fails', () async {
    fakeStore.profileName = 'Ammar';

    await container.read(profileProvider.future);

    fakeStore.failSaving = true;

    await container
        .read(profileProvider.notifier)
        .saveProfileName('New Name');

    final result = container.read(profileProvider).value;

    expect(result?.profileName, 'Ammar');
    expect(result?.saveError, isNotNull);
    expect(result?.isSaving, false);
  });

  test('retries initialization successfully after loading failure', () async {
    fakeStore.failLoading = true;

    await expectLater(
      container.read(profileProvider.future),
      throwsException,
    );

    fakeStore.failLoading = false;
    fakeStore.profileName = 'Ammar';

    await container
        .read(profileProvider.notifier)
        .retryInitialization();

    expect(
      container.read(profileProvider).value?.profileName,
      'Ammar',
    );
  });
}