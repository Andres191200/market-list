import 'theme_preference.dart';

/// Where the [ThemePreference] is kept on this device. It isn't synced to
/// the account.
///
/// The real implementation is on shared preferences; tests use an in-memory
/// fake.
abstract interface class ThemePreferenceStore {
  /// The stored [ThemePreference], or [ThemePreference.system] when none has
  /// been stored yet.
  ///
  /// Synchronous, so the app starts with the right theme and no flash of the
  /// other one.
  ThemePreference read();

  /// Stores [preference], for this and later starts of the app.
  Future<void> write(ThemePreference preference);
}
