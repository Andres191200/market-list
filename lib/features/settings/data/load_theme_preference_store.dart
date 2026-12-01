import '../../../core/error_reporting/error_reporter.dart';
import '../domain/theme_preference.dart';
import '../domain/theme_preference_store.dart';
import 'shared_preferences_theme_preference_store.dart';

/// Loads the real [ThemePreferenceStore] for the app's start.
///
/// The theme choice is a nicety, so failing to load it (e.g. a corrupt
/// preferences file on the device) mustn't keep the app from starting: the
/// failure is reported to [errorReporter] as non-fatal and the app gets a
/// store that reads [ThemePreference.system], so it follows the phone's mode.
/// That store doesn't keep what's written to it, so a choice made in the
/// drawer holds only until the app closes; the next start tries the real
/// store again.
///
/// [load] is the real loader; tests pass one that fails.
Future<ThemePreferenceStore> loadThemePreferenceStore(
  ErrorReporter errorReporter, {
  Future<ThemePreferenceStore> Function() load =
      SharedPreferencesThemePreferenceStore.load,
}) async {
  try {
    return await load();
  } catch (error, stackTrace) {
    await errorReporter.recordError(error, stackTrace);
    return const _UnavailableThemePreferenceStore();
  }
}

/// Stands in for a [ThemePreferenceStore] that couldn't be loaded: nothing is
/// stored, so it reads [ThemePreference.system] and forgets what's written.
class _UnavailableThemePreferenceStore implements ThemePreferenceStore {
  const _UnavailableThemePreferenceStore();

  @override
  ThemePreference read() => ThemePreference.system;

  @override
  Future<void> write(ThemePreference preference) async {}
}
