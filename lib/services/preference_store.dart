import 'package:shared_preferences/shared_preferences.dart';

import 'password_hasher.dart';

class PreferenceStore {
  static const String _profileNameKey = 'catalog_profile_name';
  static const String _favoriteIdsKey = 'catalog_favorite_item_ids';
  static const String _emailOrContactKey = 'catalog_profile_email';
  static const String _passwordKey = 'catalog_profile_password';
  static const String _passwordSaltKey = 'catalog_profile_password_salt';
  static const String _authStatusKey = 'catalog_profile_authenticated';
  static const String _passwordHashPrefix = 'sha256:';

  Future<String?> loadProfileName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_profileNameKey);
  }

  Future<String?> loadEmailOrContact() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_emailOrContactKey);
  }

  Future<bool> loadIsAuthenticated() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(_profileNameKey);
    final emailOrContact = prefs.getString(_emailOrContactKey);
    final passwordHash = prefs.getString(_passwordKey);
    final passwordSalt = prefs.getString(_passwordSaltKey);
    return prefs.getBool(_authStatusKey) == true &&
        name != null &&
        name.trim().isNotEmpty &&
        emailOrContact != null &&
        emailOrContact.trim().isNotEmpty &&
        passwordHash != null &&
        passwordHash.startsWith(_passwordHashPrefix) &&
        RegExp(r'^[a-f0-9]{64}$')
            .hasMatch(passwordHash.substring(_passwordHashPrefix.length)) &&
        passwordSalt != null &&
        passwordSalt.isNotEmpty;
  }

  Future<bool> authenticate({
    required String emailOrContact,
    required String password,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final storedContact = prefs.getString(_emailOrContactKey);
    final storedPassword = prefs.getString(_passwordKey);
    final storedSalt = prefs.getString(_passwordSaltKey);
    final name = prefs.getString(_profileNameKey);
    final accountMatches = storedContact != null &&
        storedContact.trim().toLowerCase() ==
            emailOrContact.trim().toLowerCase() &&
        name != null &&
        name.trim().isNotEmpty;

    var credentialsMatch = false;
    if (accountMatches && storedPassword != null) {
      if (storedPassword.startsWith(_passwordHashPrefix) &&
          storedSalt != null &&
          storedSalt.isNotEmpty) {
        credentialsMatch = PasswordHasher.verifyPassword(
          password: password,
          salt: storedSalt,
          expectedHash:
              storedPassword.substring(_passwordHashPrefix.length),
        );
      } else if (storedPassword == password) {
        credentialsMatch = true;
        final salt = PasswordHasher.generateSalt();
        await prefs.setString(_passwordSaltKey, salt);
        await prefs.setString(
          _passwordKey,
          '$_passwordHashPrefix${PasswordHasher.hashPassword(password, salt)}',
        );
      }
    }

    await prefs.setBool(_authStatusKey, credentialsMatch);
    return credentialsMatch;
  }

  Future<void> saveProfileName(String profileName) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = profileName.trim();

    if (trimmed.isEmpty) {
      await prefs.remove(_profileNameKey);
      await prefs.remove(_emailOrContactKey);
      await prefs.remove(_passwordKey);
      await prefs.remove(_passwordSaltKey);
      await prefs.setBool(_authStatusKey, false);
      return;
    }

    await prefs.setString(_profileNameKey, trimmed);
  }

  Future<void> saveAuthDetails({
    required String name,
    required String emailOrContact,
    required String password,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmedName = name.trim();
    final trimmedContact = emailOrContact.trim();

    if (trimmedName.isEmpty ||
        trimmedContact.isEmpty ||
        password.trim().isEmpty) {
      throw ArgumentError('Complete account details are required.');
    }

    final salt = PasswordHasher.generateSalt();
    final passwordHash = PasswordHasher.hashPassword(password, salt);

    await prefs.setString(_profileNameKey, trimmedName);
    await prefs.setString(_emailOrContactKey, trimmedContact);
    await prefs.setString(_passwordSaltKey, salt);
    await prefs.setString(_passwordKey, '$_passwordHashPrefix$passwordHash');
    await prefs.setBool(_authStatusKey, true);
  }

  Future<Set<String>> loadFavoriteIds() async {
    final prefs = await SharedPreferences.getInstance();
    final favoriteIds = prefs.getStringList(_favoriteIdsKey) ?? [];
    return favoriteIds.toSet();
  }

  Future<void> saveFavoriteIds(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favoriteIdsKey, ids.toList());
  }
}
