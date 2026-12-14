
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/preference_store.dart';
import '../utils/validators.dart';

/// Provides the preference store.
/// This provider can be overridden during testing.
final preferenceStoreProvider = Provider<PreferenceStore>((ref) {
  return PreferenceStore();
});

/// Immutable profile state.
class ProfileState {
  const ProfileState({
    this.profileName,
    this.isSaving = false,
    this.saveError,
  });

  final String? profileName;
  final bool isSaving;
  final String? saveError;

  ProfileState copyWith({
    String? profileName,
    bool? isSaving,
    Object? saveError = _unset,
  }) {
    return ProfileState(
      profileName: profileName ?? this.profileName,
      isSaving: isSaving ?? this.isSaving,
      saveError: identical(saveError, _unset)
          ? this.saveError
          : saveError as String?,
    );
  }

  static const Object _unset = Object();
}

/// Main profile provider.
final profileProvider =
    AsyncNotifierProvider<ProfileController, ProfileState>(
  ProfileController.new,
);

/// Handles profile initialization and saving.
class ProfileController extends AsyncNotifier<ProfileState> {
  PreferenceStore get _store => ref.read(preferenceStoreProvider);

  @override
  Future<ProfileState> build() async {
    final profileName = await _store.loadProfileName();

    return ProfileState(profileName: profileName);
  }

  /// Saves the profile name.
  Future<void> saveProfileName(String profileName) async {
    final current = state.valueOrNull;

    if (current == null || current.isSaving) return;

    final validationError = validateProfileName(profileName);

    if (validationError != null) {
      state = AsyncData(
        current.copyWith(saveError: validationError),
      );
      return;
    }

    final trimmedName = profileName.trim();

    state = AsyncData(
      current.copyWith(
        isSaving: true,
        saveError: null,
      ),
    );

    try {
      await _store.saveProfileName(trimmedName);

      state = AsyncData(
        current.copyWith(
          profileName: trimmedName,
          isSaving: false,
          saveError: null,
        ),
      );
    } catch (_) {
      state = AsyncData(
        current.copyWith(
          isSaving: false,
          saveError: 'Unable to save your profile. Please try again.',
        ),
      );
    }
  }

  /// Retries profile initialization.
  Future<void> retryInitialization() async {
    state = const AsyncLoading();

    try {
      final profileName = await _store.loadProfileName();

      state = AsyncData(
        ProfileState(profileName: profileName),
      );
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }
}