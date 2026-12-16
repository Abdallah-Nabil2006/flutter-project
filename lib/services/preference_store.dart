import 'package:shared_preferences/shared_preferences.dart';

class PreferenceStore {
  static const String _profileNameKey = 'catalog_profile_name';
  static const String _favoriteIdsKey = 'catalog_favorite_item_ids';
  static const String _emailOrContactKey = 'catalog_profile_email';
  static const String _passwordKey = 'catalog_profile_password';
  static const String _authStatusKey = 'catalog_profile_authenticated';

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
    final password = prefs.getString(_passwordKey);
    return prefs.getBool(_authStatusKey) == true &&
        name != null &&
        name.trim().isNotEmpty &&
        emailOrContact != null &&
        emailOrContact.trim().isNotEmpty &&
        password != null &&
        password.isNotEmpty;
  }

  Future<bool> authenticate({
    required String emailOrContact,
    required String password,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final storedContact = prefs.getString(_emailOrContactKey);
    final storedPassword = prefs.getString(_passwordKey);
    final name = prefs.getString(_profileNameKey);
    final credentialsMatch = storedContact != null &&
        storedContact.trim().toLowerCase() ==
            emailOrContact.trim().toLowerCase() &&
        storedPassword != null &&
        storedPassword == password &&
        name != null &&
        name.trim().isNotEmpty;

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

    await prefs.setString(_profileNameKey, trimmedName);
    await prefs.setString(_emailOrContactKey, trimmedContact);
    await prefs.setString(_passwordKey, password);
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
