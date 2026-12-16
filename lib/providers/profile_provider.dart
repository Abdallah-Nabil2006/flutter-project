import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/preference_store.dart';
import '../utils/validators.dart';

/// Provides the preference store.
/// This provider can be overridden during testing.
final preferenceStoreProvider = Provider<PreferenceStore>((ref) {
  return PreferenceStore();
});

/// Immutable profile and authentication state.
class ProfileState {
  const ProfileState({
    this.profileName,
    this.emailOrContact,
    this.isAuthenticated = false,
    this.isSignUpMode = true,
    this.isSaving = false,
    this.saveError,
  });

  final String? profileName;
  final String? emailOrContact;
  final bool isAuthenticated;
  final bool isSignUpMode;
  final bool isSaving;
  final String? saveError;

  ProfileState copyWith({
    String? profileName,
    String? emailOrContact,
    bool? isAuthenticated,
    bool? isSignUpMode,
    bool? isSaving,
    Object? saveError = _unset,
  }) {
    return ProfileState(
      profileName: profileName ?? this.profileName,
      emailOrContact: emailOrContact ?? this.emailOrContact,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isSignUpMode: isSignUpMode ?? this.isSignUpMode,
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

/// Handles profile authentication and persistence.
class ProfileController extends AsyncNotifier<ProfileState> {
  PreferenceStore get _store => ref.read(preferenceStoreProvider);

  @override
  Future<ProfileState> build() async {
    final profileName = await _store.loadProfileName();
    final emailOrContact = await _store.loadEmailOrContact();
    final isAuthenticated = await _store.loadIsAuthenticated();

    return ProfileState(
      profileName: profileName,
      emailOrContact: emailOrContact,
      isAuthenticated: isAuthenticated,
    );
  }

  /// Toggles between Sign Up and Sign In modes.
  void toggleAuthMode() {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        isSignUpMode: !current.isSignUpMode,
        saveError: null,
      ),
    );
  }

  /// Saves or updates profile authentication details.
  Future<void> saveAuthDetails({
    String? name,
    required String emailOrContact,
    required String password,
  }) async {
    final current = state.valueOrNull;
    if (current == null || current.isSaving) return;

    final nameError = current.isSignUpMode ? validateProfileName(name) : null;
    final contactError = validateEmailOrContact(emailOrContact);
    final passwordError = validatePassword(password);
    final validationError = nameError ?? contactError ?? passwordError;
    if (validationError != null) {
      state = AsyncData(current.copyWith(saveError: validationError));
      return;
    }

    state = AsyncData(current.copyWith(isSaving: true, saveError: null));

    try {
      if (current.isSignUpMode) {
        final trimmedName = name!.trim();
        await _store.saveAuthDetails(
          name: trimmedName,
          emailOrContact: emailOrContact.trim(),
          password: password,
        );

        state = AsyncData(
          current.copyWith(
            profileName: trimmedName,
            emailOrContact: emailOrContact.trim(),
            isAuthenticated: true,
            isSaving: false,
            saveError: null,
          ),
        );
        return;
      }

      final authenticated = await _store.authenticate(
        emailOrContact: emailOrContact,
        password: password,
      );
      if (!authenticated) {
        state = AsyncData(
          current.copyWith(
            isSaving: false,
            saveError: 'Email/contact or password is incorrect.',
          ),
        );
        return;
      }

      state = AsyncData(
        current.copyWith(
          profileName: await _store.loadProfileName(),
          emailOrContact: emailOrContact.trim(),
          isAuthenticated: true,
          isSaving: false,
          saveError: null,
        ),
      );
    } on Exception {
      state = AsyncData(
        current.copyWith(
          isSaving: false,
          saveError: current.isSignUpMode
              ? 'Unable to save your account. Please try again.'
              : 'Unable to sign in. Please try again.',
        ),
      );
    }
  }

  /// Legacy helper method preserving single-name saving compatibility.
  Future<void> saveProfileName(String profileName) async {
    final current = state.valueOrNull;
    if (current == null || current.isSaving) return;

    final nameError = validateProfileName(profileName);
    if (nameError != null) {
      state = AsyncData(current.copyWith(saveError: nameError));
      return;
    }

    try {
      await _store.saveProfileName(profileName.trim());
      state = AsyncData(
        current.copyWith(
          profileName: profileName.trim(),
          isAuthenticated: false,
          saveError: null,
        ),
      );
    } on Exception {
      state = AsyncData(
        current.copyWith(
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
      final emailOrContact = await _store.loadEmailOrContact();
      final isAuthenticated = await _store.loadIsAuthenticated();

      state = AsyncData(
        ProfileState(
          profileName: profileName,
          emailOrContact: emailOrContact,
          isAuthenticated: isAuthenticated,
        ),
      );
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }
}
