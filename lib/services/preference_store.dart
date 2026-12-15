import 'package:shared_preferences/shared_preferences.dart';

class PreferenceStore {
  static const String _profileNameKey = 'catalog_profile_name';
  static const String _favoriteIdsKey = 'catalog_favorite_item_ids';

  Future<String?> loadProfileName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_profileNameKey);
  }

  Future<void> saveProfileName(String profileName) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = profileName.trim();

    if (trimmed.isEmpty) {
      await prefs.remove(_profileNameKey);
      return;
    }

    await prefs.setString(_profileNameKey, trimmed);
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
