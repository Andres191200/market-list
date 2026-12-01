import 'package:shared_preferences/shared_preferences.dart';

import '../domain/theme_preference.dart';
import '../domain/theme_preference_store.dart';

/// The real [ThemePreferenceStore], on shared preferences.
class SharedPreferencesThemePreferenceStore implements ThemePreferenceStore {
  SharedPreferencesThemePreferenceStore._(this._preferences);

  /// Loads the stored [ThemePreference] into memory, so [read] can answer
  /// synchronously from the first frame on.
  static Future<SharedPreferencesThemePreferenceStore> load() async {
    final preferences = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(allowList: {_key}),
    );
    return SharedPreferencesThemePreferenceStore._(preferences);
  }

  static const _key = 'themePreference';

  final SharedPreferencesWithCache _preferences;

  @override
  ThemePreference read() {
    final stored = _preferences.getString(_key);
    return ThemePreference.values.asNameMap()[stored] ?? ThemePreference.system;
  }

  @override
  Future<void> write(ThemePreference preference) =>
      _preferences.setString(_key, preference.name);
}
