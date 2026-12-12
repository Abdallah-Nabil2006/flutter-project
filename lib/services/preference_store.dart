
import 'package:shared_preferences/shared_preferences.dart';

class PreferenceStore {
  static const String _profileNameKey = 'catalog_profile_name';
  static const String _favoriteIdsKey = 'catalog_favorite_item_ids';

  // Load the saved profile name
  Future<String?> loadProfileName() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getString(_profileNameKey);
  }

  // Save the profile name after removing extra spaces
  Future<void> saveProfileName(String profileName) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_profileNameKey, profileName.trim());
  }

  // Load favorite item IDs
  Future<Set<String>> loadFavoriteIds() async {
    final prefs = await SharedPreferences.getInstance();

    final favoriteIds = prefs.getStringList(_favoriteIdsKey) ?? [];

    return favoriteIds.toSet();
  }

  // Save favorite item IDs
  Future<void> saveFavoriteIds(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setStringList(_favoriteIdsKey, ids.toList());
  }
}
